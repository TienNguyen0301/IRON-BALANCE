extends "res://game/flail/flail_view.gd"
## Nguoi dang dung tren be da o sanh: mot tay chong hong, mot tay nam xich, bua dat canh chan.
## Giu va keo thi xoay het mot vong; cham mot cai thi vung bua may vong tren dau.

const Meta := preload("res://game/flail/meta.gd")
const REST := Vector2(-0.80, 0.40)       ## cho dat bua, ben tay phai; bua to thi xich vao cho khoi lo ra khoi man
const BRINK := 1.15                       ## tu tam toi mep man duoc dung toi day (nua man rong 1,31)
const GIRTH := 0.43                      ## bua rong nhat (nua be ngang)
const Hull := preload("res://game/flail/hull.gdshader")
const Plinth := preload("res://game/menu/plinth.gdshader")
const HEAD_SIZE := 0.58                  ## nho lai mot chut cho khoi lan nguoi
const TOP_OF := 0.17                     ## mat be cao hon san
const WHIRL := 2.7                       ## mot lan vung bua keo dai bao lau

var try_hero := ""                       ## trang Nhan vat: xem thu nguoi chua co
var try_outfit := "-"
var near := false                        ## trang Nhan vat: may quay lai gan, khong cam bua
var yaw := 0.0                           ## goc dang xoay
var held := false
var _push := 0.0                         ## da xoay con lai sau khi tha tay
var _rest := 0.0                         ## tha tay bao lau roi
var _turn := 0.0
var _rim: DirectionalLight3D
var _whirl := -1.0
var _peak := 0.3                         ## khoen moc xich cao hon tam bao nhieu
var _size := HEAD_SIZE
var turned := Callable()                 ## goi moi khung voi goc xoay, de nen troi theo
var _at := REST                          ## cho dat bua that, tinh theo be ngang cua no
var _ink: ShaderMaterial                 ## mat be da
var _tone := Color(0.45, 0.90, 1.0)
var _mood := 0                           ## dang dung kieu nao: 0 chong hong, 1 nhin bua, 2 nam tay truoc nguc
var _wait := 5.0                         ## bao lau nua thi doi the
var _lean := [0.0, 0.0]                  ## da vao the 1, the 2 bao nhieu
var _joy := -1.0                         ## dang an mung
var _foot := 0.0                         ## day bua thap hon tam bao nhieu


func _ready() -> void:
	war = Sim.new({"life": 400, "waves": [{"groups": []}], "foes": {}, "cards": {}}, 1, Meta.Campaign.kit())
	war._queue.clear()
	war.foes.clear()
	war.barrels.clear()
	war.an = Vector2.ZERO
	war.want = Vector2.ZERO
	weapon = Meta.Campaign.weapon()
	tones = Meta.tones()
	hero = try_hero if try_hero != "" else Crew.hero()
	outfit = try_outfit if try_outfit != "-" else Crew.outfit()
	sim = BattleSim.new({"id": 1, "gate_at": 16.0, "waves": [], "machines": [{"side": "L", "platform": 6.8}]}, {})
	_build_light()
	_env.background_mode = Environment.BG_CLEAR_COLOR
	_env.fog_enabled = false
	_env.ambient_light_energy = 0.85
	sun.light_energy = 1.9
	_rim = DirectionalLight3D.new()      # den vien tu sau lung, tach nguoi khoi nen
	_rim.light_color = _tone
	_rim.light_energy = 1.5
	_rim.light_cull_mask = 1             # khong chieu vao be da
	add_child(_rim)
	fx = Fx.new()
	add_child(fx)
	fx.setup(camera)
	_build_an()
	for n in an.get_children():          # tren be da thi khong can vong mau duoi chan
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is CylinderMesh:
			(n as MeshInstance3D).visible = false
	for n: MeshInstance3D in an.find_children("*", "MeshInstance3D", true, false):      # vien sang quanh than chi de nhin ra trong tran, soi gan thi rang cua
		var ink := n.material_override as ShaderMaterial
		if ink and ink.shader == Hull:
			n.queue_free()
	_build_base()
	if not near:
		me._add()
		var low := 0.0
		var top := 0.0
		for m: MeshInstance3D in me.heads[0].find_children("*", "MeshInstance3D", true, false):
			var box := (me.heads[0].global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
			low = minf(low, box.position.y)
			top = maxf(top, box.end.y)
		_size = HEAD_SIZE * clampf(1.05 / ((top - low) * HEAD_SIZE), 0.7, 1.0)      # bua can dai thi thu lai cho thap hon tay cam
		var wide := 0.0
		for m: MeshInstance3D in me.heads[0].find_children("*", "MeshInstance3D", true, false):
			var box := (me.heads[0].global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
			wide = maxf(wide, maxf(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z)))
		_size = minf(_size, GIRTH / maxf(wide, 0.01))
		wide *= _size * 1.06             # dat hoi cheo nen lan ngang hon mot chut
		_at = Vector2(maxf(REST.x, wide - BRINK), REST.y)
		_peak = maxf(0.3, top * _size - 0.03)
		_foot = -low * _size
		_ink.set_shader_parameter("load_at", _at)
		_ink.set_shader_parameter("load_r", wide * 1.15)


func _build_base() -> void:
	_ink = ShaderMaterial.new()
	_ink.shader = Plinth
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.62, 0.40, 0.16)
	gold.metallic = 0.5
	gold.roughness = 0.45
	for o: Array in [[1.13, 1.19, 0.10, -0.02, _ink], [1.135, 1.135, 0.026, 0.043, gold], [1.075, 1.10, 0.115, 0.1125, _ink]]:      # de, day dong, mat
		var c := CylinderMesh.new()
		c.top_radius = o[0]
		c.bottom_radius = o[1]
		c.height = o[2]
		c.radial_segments = 64
		c.rings = 1
		c.material = o[4]
		var m := MeshInstance3D.new()
		m.mesh = c
		m.layers = 2
		m.position = Vector3(0, LANE_Y + float(o[3]), 0)
		add_child(m)


## Doi sac theo vung: den vien, vong ky hieu.
func tint(tone: Color) -> void:
	_tone = tone
	if _rim:
		_rim.light_color = tone.lerp(Color.WHITE, 0.25)
		_ink.set_shader_parameter("tone", tone)


func place_camera() -> void:
	var from := Vector3(0, 2.25, 6.9)
	var to := Vector3(0, 1.10, 0)
	camera.fov = 21.2
	if near:
		camera.fov = 26.0
		from = Vector3(0, 2.6, 6.4)
		to = Vector3(0, 1.22, 0)
	var shape := get_viewport().get_visible_rect().size      # khung rong hon may dien thoai (may tinh bang): goc nhin mo ngang ra, nguoi khong to len roi bi cat
	var wide := shape.x / maxf(shape.y, 1.0) / (1.70 if near else 0.806)
	if wide > 1.01 and camera.keep_aspect == Camera3D.KEEP_WIDTH:
		camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(camera.fov * 0.5)) * wide))
	from = from.rotated(Vector3.UP, -yaw)      # xoay may quanh nguoi, den di theo: nhin nhu nguoi xoay
	camera.look_at_from_position(from + Vector3.UP * LANE_Y, to + Vector3.UP * LANE_Y)
	if sun and _rim:
		_rim.rotation = Vector3(deg_to_rad(-28.0), deg_to_rad(152.0) - yaw, 0)
		sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(-30.0) - yaw, 0)


## Keo ngon tay ngang `dx` diem anh.
func turn(dx: float) -> void:
	yaw += dx * 0.0085
	_push = lerpf(_push, dx * 0.0085 * 60.0, 0.4)
	_rest = 0.0


## Ve lai sanh: dung thang, khong con da xoay cu.
func home() -> void:
	yaw = 0.0
	held = false
	_push = 0.0
	_whirl = -1.0
	_joy = -1.0
	_wait = 5.0
	_mood = 0


func whirl() -> void:
	if _whirl < 0.0 and not near:
		_whirl = 0.0
		_mood = 0


## Vua thang tran tro ve: nhun nhay, gio nam tay, vung bua.
func cheer() -> void:
	whirl()
	_joy = 0.0


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_turn += delta
	if held:
		_rest = 0.0
		_push *= exp(-12.0 * delta)
	else:
		_rest += delta
		yaw += _push * delta
		_push *= exp(-2.6 * delta)
		if _rest > 2.5:                  # de yen thi tu quay ve nhin thang
			yaw = lerp_angle(wrapf(yaw, -PI, PI), 0.0, 1.0 - exp(-2.5 * delta))
	place_camera()
	if turned.is_valid():
		turned.call(wrapf(yaw, -PI, PI))
	war.events.clear()
	an.position = Vector3(0, LANE_Y + TOP_OF, 0)
	an.gait = 0.0
	an.animate(0.0, camera.global_basis, false, delta)
	an._bar.visible = false
	var breath := sin(_turn * 2.0)
	an.rotation.y = 0.10 if near else -0.16
	an._bend("Spine", 0.02 + 0.022 * breath)
	an._bend("LeftUpperLeg", -0.10)
	an._bend("RightUpperLeg", 0.07)
	if not near:
		_idle(delta)
	_hip(breath)
	if not near:
		_show_hammer(delta, breath)
	else:
		var a := an.global_transform.basis
		var s := _shoulder("Right")
		me._reach("Right", s + a * Vector3(-0.30, -0.93, 0.16 + 0.02 * breath) * _arm() * 0.96)


func _shoulder(side: String) -> Vector3:
	var bones := an._skeleton
	return bones.global_transform * bones.get_bone_global_pose(me._arms[side].up).origin


func _arm() -> float:
	return (me._arms.Right.l_up + me._arms.Right.l_low + Wielder.PALM) * an._skeleton.global_transform.basis.get_scale().x


## Dung yen mai thi nhu tuong: vai giay doi the mot lan.
func _idle(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and _whirl < 0.0:
		_mood = 0 if _mood != 0 else randi_range(1, 2)
		_wait = randf_range(5.0, 8.0) if _mood == 0 else randf_range(2.4, 3.4)
	for i in 2:
		_lean[i] = lerpf(_lean[i], float(_mood == i + 1), 1.0 - exp(-5.0 * delta))
	if _joy >= 0.0:
		_joy += delta
		an.position.y += 0.10 * absf(sin(_joy * 6.5)) * (1.0 - smoothstep(1.9, 2.5, _joy))
		if _joy > 2.6:
			_joy = -1.0
	_swing("Head", 0.10 * sin(_turn * 0.6) - 0.55 * _lean[0])
	_swing("Spine", -0.10 * _lean[0] + 0.12 * _lean[1])


## Xoay mot khuc xuong quanh truc dung.
func _swing(bone: String, angle: float) -> void:
	var bones := an._skeleton
	var b := bones.find_bone(bone)
	if b >= 0:
		var axis := (bones.get_bone_global_rest(b).basis.inverse() * Vector3.UP).normalized()
		var from := bones.get_bone_pose_rotation(b) if bone == "Spine" else bones.get_bone_rest(b).basis.get_rotation_quaternion()
		bones.set_bone_pose_rotation(b, from * Quaternion(axis, angle))


## Tay trai chong hong, khuyu dua ra ngoai; the 2: nam tay truoc nguc; an mung: gio cao.
func _hip(breath: float) -> void:
	var a := an.global_transform.basis
	var to := Vector3(0.02, -0.74 + 0.01 * breath, 0.16)
	var bow := Vector3(1.0, -0.05, -0.45)
	to = to.lerp(Vector3(0.10, -0.12, 0.62), _lean[1])
	bow = bow.lerp(Vector3(0.75, -0.8, 0.0), _lean[1])
	if _joy >= 0.0:
		var k := smoothstep(0.0, 0.25, _joy) * (1.0 - smoothstep(2.1, 2.6, _joy))
		to = to.lerp(Vector3(0.42, 0.80, 0.12), k)
		bow = bow.lerp(Vector3(1.0, -0.2, 0.1), k)
	me._reach("Left", _shoulder("Left") + a * to * _arm(), bow)


func _show_hammer(delta: float, breath: float) -> void:
	var k := 0.0
	var turned := 0.0
	if _whirl >= 0.0:
		_whirl += delta
		k = smoothstep(0.0, 0.55, _whirl) * (1.0 - smoothstep(WHIRL - 0.6, WHIRL, _whirl))
		turned = TAU * 3.0 * smoothstep(0.0, 1.0, _whirl / WHIRL)
		if _whirl >= WHIRL:
			_whirl = -1.0
			fx.burst("dust", Vector3(_at.x, LANE_Y + TOP_OF, _at.y), 0.6)
	var a := an.global_transform.basis
	var s := _shoulder("Right")
	var arm := _arm()
	var flat := Vector3(_at.x, 0, _at.y).rotated(Vector3.UP, turned)
	var at := flat * lerpf(1.0, 1.12, k) + Vector3.UP * lerpf(LANE_Y + TOP_OF + _foot, s.y + arm * 1.45, k)
	# chuoi cam: luc nghi thi ngang hong, luc vung thi gio qua dau
	var low := s + a * Vector3(-0.30, -0.52 + 0.012 * breath, 0.52) * arm
	var high := Vector3(0, s.y + arm * 0.93, 0).lerp(s, 0.35) + Vector3.UP * arm * 0.2
	low.y = maxf(low.y, LANE_Y + TOP_OF + _foot + _peak + 0.42 + me.half_grip * 0.6)
	var grip := low.lerp(high, k)
	var out := (at + Vector3.UP * maxf(0.45, _peak) * (1.0 - k) - grip).normalized()
	var x := out.cross(Vector3.UP).normalized()
	var g := me._grips[0]
	g.global_transform = Transform3D(Basis(x, out, x.cross(out)), grip)
	me._hold("Right", grip, -out, Vector3(-0.8, -0.7, -0.5).lerp(Vector3(-1.0, 0.1, 0.0), k))
	var tip := grip + out * (me.half_grip + 0.05)
	var up := Vector3.UP.lerp((tip - at).normalized(), k).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	me.heads[0].global_transform = Transform3D(Basis(side, up, side.cross(up)).rotated(up, 0.35 + turned * 0.4).scaled(Vector3.ONE * _size), at)
	var ring := at + up * _peak
	var rope: Wielder.Rope = me._ropes[0]
	rope.pull(tip, ring, tip.distance_to(ring) * lerpf(1.16, 1.02, k), LANE_Y + TOP_OF + 0.05, delta)
	me._draw_chain(me._chains[0], rope, lerpf(1.25, 1.75, k))


## O sanh thi im lang.
func _say(_id: String, _pitch := 1.0, _db := 0.0, _every := 45) -> void:
	pass
