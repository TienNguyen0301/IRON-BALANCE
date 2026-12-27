extends Node3D
## Nguoi cam bua xich: than nguoi, hai tay nam chuoi, day xich, dau bua va vet sang.
## Mot bua thi hai tay cung nam mot chuoi, nhu nguoi nem ta xich; hai bua thi moi tay mot chuoi.
## Dung chung cho An va cho doi thu trong dau truong.

const Crew := preload("res://game/flail/crew.gd")
const Sim := preload("res://game/flail/flail_sim.gd")
const Trail := preload("res://game/flail/trail.gd")
const Rope := preload("res://game/flail/rope.gd")
const LINKS := 26
## Dau bua: [model, ten nut, thu phong, chinh tam, lat nguoc]
const HEADS := {
	"hammer": ["traps/counterweight_hammer", "Hammer", 1.28, Vector3.ZERO, false],
	"mace": ["props/captain_mace", "Body", 1.75, Vector3(0, -0.62, 0), true],
	"gear": ["props/big_gear", "Gear", 1.0, Vector3.ZERO, false],
	"furnace": ["props/furnace", "Body", 0.72, Vector3(0, -1.1, 0), false],
	"dragon": ["weapons/dragon_head", "Head", 1.42, Vector3(0, -0.45, 0), false],
	"drum": ["weapons/bronze_drum", "Head", 1.22, Vector3(0, -0.42, 0), false],
	"star": ["weapons/star_mace", "Head", 1.18, Vector3(0, -0.60, 0), false],
	"anchor": ["weapons/storm_anchor", "Head", 1.45, Vector3(0, -0.50, 0), false],
}
const HALF_GRIP := 0.21                  ## nua do dai chuoi cam

var view: Node3D                         ## flail_view: cho hieu ung, camera, noi hinh giua hai nhip
var body: EnemyView
var weapon := "hammer"
var tones: Array = [Color(0.45, 0.70, 0.85), Color(1.0, 0.42, 0.08)]
var heads: Array[Node3D] = []
var twist: Array[float] = []             ## toc do xoan cua dau bua quanh day xich
var _data := BattleSim.Enemy.new()
var _trails: Array[Trail] = []
var _chains: Array[MultiMesh] = []
var _ropes: Array[Rope] = []
var _grips: Array[Node3D] = []
var _roll: Array[float] = []             ## goc lac cua tung dau bua
var _pull: Array[Vector3] = []           ## huong keo cua tung day xich (da lam muot)
var _walked := 0.0
var _face := 0.0
var _gait := 0.0
var _skid := 0.0
var _lift := {}                          ## bua dang luot tren dau tuong: 0..1
var down := 0.0                          ## 0..1: da nga xuong
var _arms := {}                          ## ben -> cac xuong va so do cua tay


func setup(v: Node3D, hero: String, outfit: String, arm: String, ring: Color) -> void:
	view = v
	weapon = arm
	_data.hp = 1.0
	_data.max_hp = 1.0
	_data.weight = 1.0
	_data.speed = 2.0
	body = EnemyView.new()
	add_child(body)
	var who := Crew.look(hero, outfit)
	body.setup(_data, {"scale": who.scale}, load("res://assets/models/%s.glb" % who.model))
	Crew.dress(body._model, hero, outfit)
	body.side_offset = 0.0
	for n in body.get_children():        # vong duoi chan, de tim ra ngay giua dam linh
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is CylinderMesh:
			var disc := (n as MeshInstance3D).mesh.duplicate() as CylinderMesh      # vong cua linh dung chung mot luoi, An co vong rieng
			disc.material = disc.material.duplicate()
			(n as MeshInstance3D).mesh = disc
			disc.top_radius = 0.62
			disc.bottom_radius = 0.62
			(disc.material as StandardMaterial3D).albedo_color = ring
	var bones := body._skeleton
	for side: String in ["Left", "Right"]:
		var a := {"up": bones.find_bone(side + "UpperArm"), "low": bones.find_bone(side + "LowerArm"), "hand": bones.find_bone(side + "Hand")}
		var s := bones.get_bone_global_rest(a.up)
		var e := bones.get_bone_global_rest(a.low)
		var w := bones.get_bone_global_rest(a.hand)
		a.r_up = s.basis.orthonormalized()
		a.r_low = e.basis.orthonormalized()
		a.d_up = (e.origin - s.origin).normalized()
		a.d_low = (w.origin - e.origin).normalized()
		a.l_up = s.origin.distance_to(e.origin)
		a.l_low = e.origin.distance_to(w.origin) + 0.07      # toi giua long ban tay
		_arms[side] = a


func _add() -> void:
	var look: Array = HEADS[weapon]
	var src: Node3D = view._model(look[0], Vector3.ZERO)
	var part := src.find_child(look[1], true, false) as Node3D
	var h := Node3D.new()
	add_child(h)
	part.owner = null
	part.get_parent().remove_child(part)
	h.add_child(part)
	part.transform = Transform3D(Basis.from_scale(Vector3.ONE * look[2] / 1.28), look[3] * look[2] / 1.28)
	if look[4]:                          # chuy: can quay ve phia tay
		part.transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO) * part.transform
	for m in h.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	src.queue_free()
	heads.append(h)
	var t := Trail.new()
	t.tones = tones
	add_child(t)
	_trails.append(t)
	var line := MultiMesh.new()
	line.transform_format = MultiMesh.TRANSFORM_3D
	line.mesh = view._link_mesh()
	line.instance_count = LINKS
	var n := MultiMeshInstance3D.new()
	n.multimesh = line
	n.custom_aabb = AABB(Vector3(-20, -5, -130), Vector3(40, 20, 160))
	add_child(n)
	_chains.append(line)
	_roll.append(0.0)
	_ropes.append(Rope.new())
	twist.append(0.0)
	_pull.append(Vector3.RIGHT if heads.size() == 1 else Vector3.LEFT)
	_grips.append(_handle())


## Chuoi go bit dong o hai dau, dau truoc co khoen moc xich.
func _handle() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var part := func(r: float, h: float, y: float, color: Color) -> void:
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = h
		c.radial_segments = 10
		c.rings = 1
		var ink := StandardMaterial3D.new()
		ink.albedo_color = color
		ink.roughness = 0.7
		c.material = ink
		var m := MeshInstance3D.new()
		m.mesh = c
		m.position.y = y
		n.add_child(m)
	part.call(0.052, HALF_GRIP * 2.0, 0.0, Color(0.36, 0.20, 0.12))
	part.call(0.075, 0.07, HALF_GRIP, Color(0.92, 0.66, 0.24))
	part.call(0.075, 0.07, -HALF_GRIP, Color(0.92, 0.66, 0.24))
	return n


## who: at, was, vel, balls; `size`: ban kinh dau bua; `hide`: dang nhap nhay sau khi trung don.
func show_all(who: Object, size: float, hide_now: bool, delta: float, moving: bool) -> void:
	while heads.size() < who.balls.size():
		_add()
	_show_body(who, hide_now, delta, moving)
	for i in who.balls.size():
		_show_ball(i, who.balls[i], size, delta)


## Thua dau: nga ngua ra.
func topple() -> void:
	create_tween().tween_property(self, "down", 1.0, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _show_body(who: Object, hide_now: bool, delta: float, moving: bool) -> void:
	var speed: float = who.vel.length()
	body.position = view.spot(view.between(who.was, who.at))
	_gait = lerpf(_gait, clampf(speed / 5.0, 0.0, 1.0) if moving else 0.0, 1.0 - exp(-12.0 * delta))
	body.gait = _gait
	_walked += speed * delta * 0.45
	var two: bool = who.balls.size() > 1
	var here: Vector2 = view.between(who.was, who.at)      # cho dang ve, de nguoi va tay xoay deu
	var way: Vector2 = view.between(who.balls[0].was, who.balls[0].at) - here
	if two:                              # moi tay mot ben: xoay nguoi cho tay phai ve phia bua mot, tay trai ve phia bua hai
		var right: Vector2 = way.normalized() - (view.between(who.balls[1].was, who.balls[1].at) - here).normalized()
		if right.length() > 0.5:
			_face = lerp_angle(_face, atan2(right.y, -right.x), 1.0 - exp(-12.0 * delta))
	else:                                # mat nhin theo bua
		_face = lerp_angle(_face, atan2(way.x, way.y), 1.0 - exp(-14.0 * delta))
	body.animate(_walked, view.camera.global_basis, moving and speed > 0.8, delta)
	body.rotation.y = _face
	# nga nguoi nguoc phia bua cho can voi suc keo
	body._model.rotation.x = 0.0 if two else -clampf(who.balls[0].vel.length() / Sim.FAST, 0.0, 1.0) * 0.38
	if down > 0.0:
		body._model.rotation.x = -1.45 * down
	body._bar.visible = false
	body.visible = not hide_now
	for i in mini(2, who.balls.size()):
		var b: Object = who.balls[i]
		var there: Vector2 = view.between(b.was, b.at) - here
		var d := Vector3(there.x, 0.0, there.y).normalized()
		_pull[i] = _pull[i].lerp(d, 1.0 - exp(-24.0 * delta)).normalized() if _pull[i].dot(d) > -0.95 else d
		_grab(i, two, clampf(b.vel.length() / 11.0, 0.0, 1.0))
	if moving and speed > 9.0:
		_skid -= delta
		if _skid <= 0.0:
			_skid = 0.10
			view.fx.burst("dust", body.position, 0.28)


## Dat chuoi xich truoc nguoi theo huong keo, roi uon tay cho long ban tay nam dung vao chuoi.
func _grab(i: int, two: bool, taut: float) -> void:
	var bones := body._skeleton
	var side := "Right" if i == 0 else "Left"
	var size := bones.global_transform.basis.get_scale().x
	var sh := bones.global_transform * bones.get_bone_global_pose(_arms[side].up).origin
	if not two:
		sh = (sh + bones.global_transform * bones.get_bone_global_pose(_arms.Left.up).origin) * 0.5
	var arm: float = (_arms[side].l_up + _arms[side].l_low) * size
	var out := (_pull[i] + Vector3.DOWN * lerpf(0.75, 0.16, taut)).normalized()
	var mid := sh + out * arm * (lerpf(0.72, 0.95, taut) if two else lerpf(0.66, 0.84, taut))
	var g := _grips[i]
	var x := out.cross(Vector3.UP).normalized()
	g.visible = body.visible
	g.global_transform = Transform3D(Basis(x, out, x.cross(out)), mid)
	if two:
		_reach(side, mid)
	else:                                # tay phai nam phia truoc, tay trai nam ngay sau
		_reach("Right", mid + out * 0.085)
		_reach("Left", mid - out * 0.085)


## Hai khuc tay toi mot diem: khuyu chui xuong va ra ngoai.
func _reach(side: String, goal: Vector3, bow := Vector3.ZERO) -> void:
	var bones := body._skeleton
	var a: Dictionary = _arms[side]
	var to: Vector3 = bones.global_transform.affine_inverse() * goal
	var from := bones.get_bone_global_pose(a.up).origin
	var d := to - from
	var far := clampf(d.length(), absf(a.l_up - a.l_low) + 0.01, (a.l_up + a.l_low) * 0.995)
	d = d.normalized()
	var along: float = (a.l_up * a.l_up - a.l_low * a.l_low + far * far) / (2.0 * far)
	var pole := bow if bow != Vector3.ZERO else Vector3(0.55 if side == "Left" else -0.55, -1.0, -0.35)
	pole = (pole - d * pole.dot(d)).normalized()
	var elbow := from + d * along + pole * sqrt(maxf(0.0, a.l_up * a.l_up - along * along))
	_turn(a.up, Quaternion(a.d_up, (elbow - from).normalized()), a.r_up)
	_turn(a.low, Quaternion(a.d_low, (from + d * far - elbow).normalized()), a.r_low)


func _turn(bone: int, spin: Quaternion, rest: Basis) -> void:
	var bones := body._skeleton
	var up := bones.get_bone_global_pose(bones.get_bone_parent(bone)).basis.orthonormalized()
	bones.set_bone_pose_rotation(bone, (up.inverse() * Basis(spin) * rest).get_rotation_quaternion())


func _show_ball(i: int, b: Object, r: float, delta: float) -> void:
	var h := heads[i]
	var v: float = b.vel.length()
	var heat := clampf((v - 5.0) / (Sim.SMASH * 1.55 - 5.0), 0.0, 1.0)
	var size := 1.28 * r / Sim.HEAD
	var land: RefCounted = view.war.land
	var over := 1.0 if land.wall(b.at) else 0.0      # quet ngang dau tuong thi bua luot len tren
	_lift[i] = lerpf(_lift.get(i, 0.0), over, 1.0 - exp(-14.0 * delta))
	var at: Vector3 = view.spot(view.between(b.was, b.at), 0.35 * size + 0.55 * clampf(v / 14.0, 0.0, 1.0) + 1.15 * _lift[i])
	var g := _grips[mini(i, _grips.size() - 1)].global_transform
	var tip := g.origin + g.basis.y * (HALF_GRIP + 0.05)
	# dau xich cua bua luon quay ve phia tay
	var up := (tip - at).normalized()
	up = up.lerp(Vector3.UP, 0.25).normalized()
	twist[i] *= exp(-5.0 * delta)
	_roll[i] += (v * 0.12 + twist[i]) * delta
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	h.global_transform = Transform3D(Basis(side, up, side.cross(up)).rotated(up, _roll[i]).scaled(Vector3.ONE * size), at)
	_trails[i].wide = r * 0.95
	_trails[i].feed(at, heat, delta)
	var rope := _ropes[i]
	rope.cut = Rope.N / 2 if b.loose else -1
	# do dai that cua xich: tu chuoi toi khoen bua khi bua vang het tam
	var hold := Vector2(tip.x - body.position.x, tip.z - body.position.z).length()
	var level: float = maxf(0.4, b.len - hold - 0.56 * size)
	rope.pull(tip, at + up * 0.62 * size, sqrt(level * level + 0.36) * 1.03, view.LANE_Y + 0.08, delta)
	_draw_chain(_chains[i], rope, b.len)
	if v > 1.0 and v < 6.0 and randf() < delta * 8.0:
		view.fx.burst("dust", view.spot(b.at), 0.3)


## Cac mat xich noi theo day vat ly; cho dut thi bo trong.
func _draw_chain(line: MultiMesh, rope: Rope, full: float) -> void:
	var n := clampi(ceili(full * 0.86 / (0.2 * 1.5 * 0.72)), 2, LINKS)      # so mat xich khong doi, xich khong nhap nhay
	line.visible_instance_count = n
	var last := rope.at(0.0)
	for i in n:
		var p := rope.at((i + 1.0) / n)
		if rope.cut >= 0 and int((i + 0.5) / n * Rope.N) == rope.cut:
			line.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), p))
			last = p
			continue
		var up := (last - p).normalized() if last.distance_to(p) > 0.001 else Vector3.UP
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var face := Basis(side, up, side.cross(up)) if i % 2 else Basis(side.cross(up), up, -side)
		line.set_instance_transform(i, Transform3D(face.scaled(Vector3.ONE * 1.5), (last + p) * 0.5))
		last = p
