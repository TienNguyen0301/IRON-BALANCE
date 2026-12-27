class_name EnemyView
extends Node3D
## Hinh cua mot ten dich: buoc di bang xuong, thanh mau, so trong luong khi dung tren san.

const LEG := 0.55
const KNEE := 0.8
const ARM := 0.4
const CROWD := 14                        ## dong hon chung nay thi linh thuong doi dang chan tay cach mot khung mot lan

var data: BattleSim.Enemy
var side_offset := 0.0
var shown := 0.0                ## vi tri dang hien tren duong
var lane_x := 0.0
var _model: Node3D
var _skeleton: Skeleton3D
var _bones := {}                ## ten -> [chi so, goc nghi, truc gap]
## Thanh mau va hai dong chu chi dung khi can den lan dau: dam linh vao san nhanh hon, moi khung bot vat phai di theo.
var _bar: Node3D:
	get:
		if _bar == null:
			_make_bar()
		return _bar
var _bar_fill: MeshInstance3D
var _weight: Label3D:
	get:
		if _weight == null:
			_make_weight()
		return _weight
var _height: float
var _flash := 0.0
var _lit := false
var _glow := -1.0                       ## con sang bao lau; am = da tat duoc bao lau
var _skins: Array = []                  ## [mat luoi, so mat, vat lieu goc, ban sang choi]
static var _bright := {}                ## vat lieu goc -> ban sang choi, dung chung ca dam
var _beast := false
var _say: Label3D:
	get:
		if _say == null:
			_make_say()
		return _say
var _has := {}                           ## thu nao trong ba thu tren da dung
var _legs: Array = []                    ## [chi so, goc nghi, truc gap] cua cac xuong dang di, theo thu tu trong _walk
var _step := Vector2.INF                 ## dang vua dat, de khong dat lai y nguyen
var _shown_hp := -1.0
var _quick := false                      ## dang chup nguoi ve truoc vi chay nhanh
static var _frame := -1
static var _busy_now := 0                ## khung nay da co bao nhieu linh doi dang
static var _busy_last := 0
var _say_left := 0.0
var _lean := 0.0
static var _shared := {}                ## luoi dung chung: vong chan, thanh mau
var posed := false                       ## dang dung canh va da dung dang xong
var gait := -1.0                         ## >= 0: bien do buoc chan, de chan khong bat dau / dung dot ngot


func setup(e: BattleSim.Enemy, def: Dictionary, scene: PackedScene) -> void:
	data = e
	shown = e.s
	lane_x = BattleView.LANE_X * (e.lane * 2 - 1)
	side_offset = ((e.id * 37) % 5 - 2) * 0.13 if not e.boss else 0.0
	_model = scene.instantiate()
	_model.scale = Vector3.ONE * float(def.scale)
	add_child(_model)
	_height = (_model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_aabb().size.y * float(def.scale)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	_beast = _skeleton.find_bone("LeftFrontLeg") >= 0
	if def.has("weapon"):
		var grip := BoneAttachment3D.new()
		grip.bone_name = "RightHand"
		_skeleton.add_child(grip)
		var arm: Node3D = (load("res://assets/models/%s.glb" % def.weapon) as PackedScene).instantiate()
		var rest := _skeleton.get_bone_global_rest(_skeleton.find_bone("RightHand"))
		# cam ngang tam tay, dau vu khi chuc len va nga ra ngoai de nhin tu tren van thay, tinh theo huong cua ca model
		arm.basis = rest.basis.inverse().orthonormalized() * Basis.from_euler(Vector3(-0.1, 0, 0.42)) * Basis.from_scale(Vector3.ONE * float(def.get("hold", 1.0)))
		arm.position = rest.basis.inverse() * Vector3(0, -0.12, 0.10)
		grip.add_child(arm)
	for b: String in (["LeftFrontLeg", "RightFrontLeg", "LeftBackLeg", "RightBackLeg", "Neck", "Tail"] if _beast else ["LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftUpperArm", "RightUpperArm", "Spine"]):
		var i := _skeleton.find_bone(b)
		_bones[b] = [i, _skeleton.get_bone_rest(i).basis.get_rotation_quaternion(), _skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion().inverse() * Vector3.RIGHT]
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var own := m.get_active_material(i) as ShaderMaterial
			if own == null or not own.shader.resource_path.ends_with("ib_painted.gdshader"):
				continue
			if not _bright.has(own):
				var hot := own.duplicate() as ShaderMaterial
				hot.set_shader_parameter("hit", 1.0)
				_bright[own] = hot
			_skins.append([m, i, own, _bright[own]])
	var disc := MeshInstance3D.new()
	var r := 0.9 if e.boss else 0.62 if e.weight >= 3.0 else 0.45
	if not _shared.has(r):
		var plane := CylinderMesh.new()
		plane.top_radius = r
		plane.bottom_radius = r
		plane.height = 0.02
		plane.radial_segments = 24
		plane.rings = 0
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(0.98, 0.34, 0.16, 0.75)
		plane.material = paint
		_shared[r] = plane
	disc.mesh = _shared[r]
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position.y = 0.06
	add_child(disc)
	if not _beast:
		for b: String in ["LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftUpperArm", "RightUpperArm"]:
			_legs.append(_bones[b])
		_quick = e.speed > 1.5
		_bend("Spine", 0.22 if _quick else 0.05)
	_has.clear()


func _make_weight() -> void:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 110
	l.outline_size = 34
	l.pixel_size = 0.006
	l.modulate = Color(1, 0.88, 0.5)
	l.outline_modulate = Color(0.12, 0.08, 0.07)
	l.text = String.num(data.weight, 1).trim_suffix(".0")
	l.position.y = _height + 0.55
	l.visible = false
	add_child(l)
	_weight = l
	_has.weight = l


func _make_bar() -> void:
	var n := Node3D.new()
	n.position.y = _height + 0.18
	n.visible = false
	add_child(n)
	var w := 1.5 if data.boss else 0.9
	n.add_child(_quad(Vector2(w + 0.08, 0.2), Color(0.1, 0.08, 0.08), 1))
	_bar_fill = _quad(Vector2(w, 0.12), Color(0.95, 0.42, 0.2), 2)
	n.add_child(_bar_fill)
	_bar = n
	_has.bar = n
	_shown_hp = -1.0


func _make_say() -> void:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = BattleView.INK
	l.outline_size = BattleView.INK_EDGE
	l.pixel_size = 0.0075
	l.modulate = Color(1.0, 0.45, 0.3)
	l.outline_modulate = Color(0.12, 0.06, 0.05)
	l.position.y = _height + 1.2
	l.visible = false
	add_child(l)
	_say = l
	_has.say = l


## Bat hoac tat mot trong ba thu tren; chua dung ma can tat thi khoi dung.
func _show_part(id: String, on: bool) -> void:
	if on:
		(_weight if id == "weight" else _bar if id == "bar" else _say).visible = true
	elif _has.has(id):
		(_has[id] as Node3D).visible = false


func _quad(size: Vector2, color: Color, order: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key := [size, color]
	if _shared.has(key):
		m.mesh = _shared[key]
		return m
	var q := QuadMesh.new()
	_shared[key] = q
	q.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.no_depth_test = true
	mat.render_priority = order
	q.material = mat
	m.mesh = q
	return m


func animate(s: float, cam: Basis, moving: bool, delta: float) -> void:
	var p := s * TAU / (1.5 if data.speed < 1.5 else 2.1)
	var a := sin(p) if moving else 0.0
	if gait >= 0.0:
		a = sin(p) * gait
	if _beast:
		_bend("LeftFrontLeg", a * 0.42)
		_bend("RightBackLeg", a * 0.42)
		_bend("RightFrontLeg", -a * 0.42)
		_bend("LeftBackLeg", -a * 0.42)
		_bend("Neck", 0.08 * cos(p))
		_lean = lerpf(_lean, -0.22 if data.stance == 1 else 0.0, 1.0 - exp(-6.0 * delta))
		_model.rotation.x = _lean
	elif gait >= 0.0 or data.boss or data.weight >= 3.0 or not moving or _my_turn():
		_walk(p, a)
	_model.position.y = absf(cos(p)) * 0.05
	_model.rotation.z = sin(p) * (0.05 if data.weight >= 3.0 else 0.025)
	if data.on_platform:
		_weight.text = String.num(data.weight, 1).trim_suffix(".0")
	_say_left -= delta
	_show_part("say", _say_left > 0.0)
	_after(cam, delta)


## Dam dong thi moi linh thuong chi doi dang chan tay cach khung, nua dam khung nay nua dam khung sau. Cho dung va huong van theo tung khung.
func _my_turn() -> bool:
	var now := Engine.get_process_frames()
	if now != _frame:
		_frame = now
		_busy_last = _busy_now
		_busy_now = 0
	_busy_now += 1
	return _busy_last <= CROWD or (now + data.id) % 2 == 0


func _walk(p: float, a: float) -> void:
	var knee := cos(p) * KNEE * (gait if gait >= 0.0 else 1.0)
	var step := Vector2(a, knee)
	if gait < 0.0 and step == _step:     # dung yen: dang van nhu khung truoc
		return
	_step = step
	if gait >= 0.0 or _quick != (data.speed > 1.5):      # nhan vat con duoc uon them o noi khac: moi khung phai tra ve the goc
		_quick = data.speed > 1.5
		_bend("Spine", 0.22 if _quick else 0.05)
	_set_leg(_legs[0], a * LEG)
	_set_leg(_legs[1], -a * LEG)
	_set_leg(_legs[2], maxf(0.0, knee))
	_set_leg(_legs[3], maxf(0.0, -knee))
	_set_leg(_legs[4], -a * ARM)
	_set_leg(_legs[5], a * ARM)


func _set_leg(b: Array, angle: float) -> void:
	_skeleton.set_bone_pose_rotation(b[0], (b[1] as Quaternion) * Quaternion(b[2] as Vector3, angle))


func _after(cam: Basis, delta: float) -> void:
	_show_part("weight", data.on_platform)
	var hurt_now := data.hp < data.max_hp or data.boss
	_show_part("bar", hurt_now)
	if hurt_now:
		_bar.global_basis = cam
		if data.hp != _shown_hp:
			_shown_hp = data.hp
			var r := clampf(data.hp / data.max_hp, 0.0, 1.0)
			var full := (_bar_fill.mesh as QuadMesh).size.x
			_bar_fill.scale.x = maxf(r, 0.001)
			_bar_fill.position.x = -full * (1.0 - r) * 0.5
	if _flash > 0.0:
		_flash -= delta
		_model.position.x = sin(_flash * 90.0) * 0.08
	_glow -= delta
	_light_up(_glow > 0.0)


func _bend(bone: String, angle: float) -> void:
	var b: Array = _bones[bone]
	_skeleton.set_bone_pose_rotation(b[0], (b[1] as Quaternion) * Quaternion(b[2] as Vector3, angle))


## Dang loe sang, rung hay noi: con phai ve tiep.
func busy() -> bool:
	return _lit or _glow > 0.0 or _flash > 0.0 or _say_left > 0.0 or (_has.has("bar") and _bar.visible) != (data.hp < data.max_hp)


func say(text: String, seconds: float) -> void:
	if _say.text != text:
		_say.text = text
	_say_left = seconds


## Loe sang mot nhip khi trung don.
func _light_up(on: bool) -> void:
	if on == _lit:
		return
	_lit = on
	for s: Array in _skins:
		(s[0] as MeshInstance3D).set_surface_override_material(s[1], s[3] if on else null)


func hurt() -> void:
	_flash = 0.35
	if _glow < -0.22:                    # nhieu bay danh don dap thi khong nhap nhay lien tuc
		_glow = 0.1


## Bi dap bep roi tan bien. Khong mau me.
func squash() -> void:
	for id: String in _has:
		(_has[id] as Node3D).visible = false
	var t := create_tween()
	t.tween_property(self, "scale", scale * Vector3(1.35, 0.12, 1.35), 0.07)
	t.tween_interval(0.35)
	t.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.18)
	t.tween_callback(queue_free)


func enter_gate() -> void:
	var t := create_tween()
	t.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
	t.tween_callback(queue_free)
