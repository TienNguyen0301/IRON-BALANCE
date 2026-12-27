extends Node3D
## Hieu ung don danh cua che do Thu Thanh: hinh ve tay (assets/textures/vfx) va hat bay.
## Moi thu lay tu kho dung san, danh don dong may khong phai tao them gi giua tran.

const DIR := "res://assets/textures/vfx/%s.png"
const KINDS := ["crack", "shock", "boom", "hit_teal", "slash", "geyser", "bolt", "comet", "gust", "seal", "beam", "clash", "puff_a", "puff_dark", "lightning", "ring", "flare"]
## Do cong sang cua tung hinh; con lai la phu len canh.
const GLOW := {"hit_teal": 0.55, "slash": 0.5, "bolt": 0.5, "comet": 0.45, "beam": 0.75, "clash": 0.8, "gust": 0.35, "crack": 0.0, "shock": 0.15, "puff_a": 0.0, "puff_dark": 0.0, "lightning": 0.7, "ring": 0.6, "flare": 0.9}
const THICK := ["boom", "puff_a", "puff_dark", "geyser", "gust"]      ## hinh day, che duoc nguoi: thua di o cho nguoi dung
const POOL := 72

enum {FACE, FLAT, ALONG, STAND}


class Bit:
	var node: MeshInstance3D
	var mat: ShaderMaterial
	var on := false
	var thick := false
	var born := 0                         ## lan dung thu may, de biet hinh da bi lay di chua
	var way := FACE
	var age := 0.0
	var life := 1.0
	var from: Vector3
	var to: Vector3
	var size: Vector2
	var start := 0.4                      ## co luc dau so voi co cuoi
	var roll := 0.0
	var spin := 0.0
	var dir := Vector3.RIGHT
	var hold := 0.35                      ## phan doi giu nguyen do dam truoc khi tan
	var near := 0.0                       ## nhich ve phia ong kinh de khong bi linh che


var camera: Camera3D
var guard: Array[Vector3] = []           ## giua than cua nhung nguoi khong duoc che (toi da hai)
var _keep := Vector4(-9, -9, -9, -9)
var _soft := 0.0
var _bits: Array[Bit] = []
var _next := 0
var _tex := {}
static var _kept := {}
var _ratio := {}
var _bursts := {}                        ## ten -> [cac cum hat, luot]


func setup(cam: Camera3D) -> void:
	camera = cam
	for k: String in KINDS:
		if not _kept.has(k):
			_kept[k] = load(DIR % k)      # giu lai giua cac tran: khoi mo lai hinh moi lan vao
		_tex[k] = _kept[k]
		_ratio[k] = float(_tex[k].get_height()) / _tex[k].get_width()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	for i in POOL:
		var b := Bit.new()
		b.mat = ShaderMaterial.new()
		b.mat.shader = preload("res://game/siege/fx.gdshader")
		b.node = MeshInstance3D.new()
		b.node.mesh = quad
		b.node.material_override = b.mat
		b.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.node.visible = false
		add_child(b.node)
		_bits.append(b)
	_make("dust", ["puff_a", "puff_b"], 6, 8, 0.6, 3.8, -0.6, Vector2(0.4, 1.05), true)
	_make("smoke", ["puff_dark"], 2, 10, 0.9, 2.6, 1.5, Vector2(0.6, 1.2), true)
	_make("chips", ["chip_a", "chip_b"], 6, 9, 0.75, 7.0, -17.0, Vector2(0.18, 0.42), false)
	_make("armor", ["chip_a", "chip_b"], 2, 16, 1.0, 9.5, -17.0, Vector2(0.35, 0.8), false, Color(1.0, 0.72, 0.32))
	_make("sparks", ["star"], 5, 14, 0.45, 9.0, -14.0, Vector2(0.14, 0.4), false)
	_make("ice", ["chip_a", "star"], 3, 16, 0.8, 7.5, -15.0, Vector2(0.22, 0.55), false, Color(0.62, 0.92, 1.0))
	_make("gems", ["star", "chip_b"], 3, 16, 0.8, 8.0, -13.0, Vector2(0.22, 0.55), false, Color(0.86, 0.52, 1.0))
	_make("wood", ["wood"], 2, 7, 0.75, 6.5, -16.0, Vector2(0.3, 0.55), false)


func _make(id: String, tex: Array, count: int, amount: int, life: float, speed: float, fall: float, size: Vector2, soft: bool, tone := Color.WHITE) -> void:
	var list: Array[CPUParticles3D] = []
	for i in count:
		var p := CPUParticles3D.new()
		var q := QuadMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.albedo_texture = load(DIR % tex[i % tex.size()])
		m.disable_fog = true
		q.material = m
		p.mesh = q
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = amount
		p.lifetime = life
		p.lifetime_randomness = 0.35
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = 0.7
		p.emission_ring_inner_radius = 0.2
		p.emission_ring_height = 0.1
		p.direction = Vector3.UP
		p.spread = 75.0 if soft else 48.0
		p.initial_velocity_min = speed * 0.45
		p.initial_velocity_max = speed
		p.gravity = Vector3(0, fall, 0)
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -40.0 if soft else -420.0
		p.angular_velocity_max = 40.0 if soft else 420.0
		p.damping_min = 3.0 if soft else 0.0
		p.damping_max = 5.0 if soft else 0.0
		p.scale_amount_min = size.x
		p.scale_amount_max = size.y
		var grow := Curve.new()
		for v: Vector2 in ([Vector2(0, 0.35), Vector2(0.35, 0.85), Vector2(1, 1.1)] if soft else [Vector2(0, 1), Vector2(0.7, 1), Vector2(1, 0)]):
			grow.add_point(v)
		p.scale_amount_curve = grow
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 0.44 if soft else 0.95))
		ramp.set_color(1, Color(1, 1, 1, 0.0 if soft else 1.0))
		ramp.add_point(0.35, Color(1, 1, 1, 0.28 if soft else 1.0))      # bui mong dan ra, khong thanh cuc trang
		p.color_ramp = ramp
		p.color = tone
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		list.append(p)
	_bursts[id] = [list, 0]


## Tung mot cum hat: bui, khoi, da vun, van go.
## `way`: huong bi danh van di; de trong thi tung deu len tren.
func burst(id: String, at: Vector3, big := 1.0, way := Vector3.ZERO) -> void:
	var own: Array = _bursts[id]
	var p: CPUParticles3D = own[0][own[1]]
	own[1] = (own[1] + 1) % own[0].size()
	p.position = at
	p.scale = Vector3.ONE * big
	var soft := id in ["dust", "smoke"]
	p.direction = Vector3.UP if way == Vector3.ZERO else (way.normalized() + Vector3.UP * 0.45).normalized()
	p.spread = (75.0 if soft else 48.0) if way == Vector3.ZERO else 30.0
	p.restart()
	p.emitting = true


## `size` la be ngang trong the gioi. `opts`: way, start, roll, spin, to, dir, hold, tint, power, near, tall, wait, mono (mac dinh: tint dam mau thi nhuom han).
func play(kind: String, at: Vector3, size: float, life: float, opts := {}) -> Bit:
	var b := _bits[_next]
	for i in POOL:                       # uu tien o trong, het cho moi lay hinh cu nhat
		var c := _bits[(_next + i) % POOL]
		if not c.on:
			b = c
			_next = (_next + i) % POOL
			break
	_next = (_next + 1) % POOL
	b.on = true
	b.born += 1
	b.way = opts.get("way", FACE)
	b.age = -float(opts.get("wait", 0.0))
	b.life = life
	b.from = at
	b.to = opts.get("to", at)
	b.size = Vector2(size, size * _ratio[kind] * float(opts.get("tall", 1.0)))
	b.start = opts.get("start", 0.4)
	b.roll = opts.get("roll", 0.0)
	b.spin = opts.get("spin", 0.0)
	b.dir = opts.get("dir", Vector3.RIGHT)
	b.hold = opts.get("hold", 0.35)
	b.near = opts.get("near", 1.3 if b.way == FACE else 0.0)
	b.mat.render_priority = 0 if b.way == FLAT else 2
	b.mat.set_shader_parameter(&"tex", _tex[kind])
	b.mat.set_shader_parameter(&"glow", GLOW.get(kind, 0.3))
	var tint: Color = opts.get("tint", Color.WHITE)
	b.mat.set_shader_parameter(&"tint", tint)
	b.mat.set_shader_parameter(&"mono", opts.get("mono", 1.0 if tint.s > 0.3 and kind not in ["ring", "flare", "lightning"] else 0.0))
	b.mat.set_shader_parameter(&"power", opts.get("power", 1.25))
	b.mat.set_shader_parameter(&"cut", 0.0)
	b.thick = not guard.is_empty() and kind in THICK
	b.mat.set_shader_parameter(&"soft", _soft if b.thick else 0.0)
	_place(b)
	return b


## Tat som mot hinh dang giu (an cua long). `born` de khong tat nham hinh da dung vao viec khac.
func stop(b: Bit, born: int) -> void:
	if b and b.on and b.born == born:
		b.hold = 0.0
		b.life = 0.25
		b.age = 0.0
		b.start = 1.0


func _place(b: Bit) -> void:
	b.node.visible = b.age >= 0.0
	if b.age < 0.0:
		return
	var k := clampf(b.age / b.life, 0.0, 1.0)
	var grow := 1.0 - pow(1.0 - minf(1.0, b.age / minf(b.life, 0.4)), 3.0)
	var s := b.size * lerpf(b.start, 1.0, grow)
	var cam := camera.global_basis
	var at := b.from.lerp(b.to, k)
	var turn := b.roll + b.spin * b.age
	var face: Basis
	match b.way:
		FLAT:
			face = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -PI / 2)
		ALONG:
			var x := b.dir.normalized()
			var z := (cam.z - x * x.dot(cam.z)).normalized()
			face = Basis(x, z.cross(x), z)
		STAND:                            # chan o dung cho, moc len tren man hinh
			face = cam
			at += cam.y * s.y * 0.44
		_:
			face = cam * Basis(Vector3.BACK, turn)
	at += cam.z * b.near
	b.node.global_transform = Transform3D(face * Basis.from_scale(Vector3(s.x, s.y, 1.0)), at)
	if k > b.hold:                           # chua toi luc tan thi khoi gui xuong may ve
		b.mat.set_shader_parameter(&"cut", clampf((k - b.hold) / (1.0 - b.hold), 0.0, 1.0))


## Nguoi dang o dau tren man hinh.
func _look() -> void:
	if guard.is_empty():
		return
	var page := get_viewport().get_visible_rect().size
	var a := camera.unproject_position(guard[0])
	var b := camera.unproject_position(guard[-1])
	_keep = Vector4(a.x / page.x, a.y / page.y, b.x / page.x, b.y / page.y)
	_soft = camera.unproject_position(guard[0] + camera.global_basis.y * 1.5).distance_to(a) / page.y


func _process(delta: float) -> void:
	if Engine.time_scale < 1.0:              # tran dang cham lai: hinh no tan nhanh gap doi canh cho khoi che nguoi
		delta *= minf(2.0, 1.0 / maxf(Engine.time_scale, 0.01))
	_look()
	for b in _bits:
		if not b.on:
			continue
		if b.thick:
			b.mat.set_shader_parameter(&"keep", _keep)
			b.mat.set_shader_parameter(&"soft", _soft)
		b.age += delta
		if b.age >= b.life:
			b.on = false
			b.node.visible = false
		else:
			_place(b)
