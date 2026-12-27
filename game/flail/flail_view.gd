extends BattleView
## Canh che do Bua Xich: san da co tuong hai ben, An keo bua xich, dam linh, thung than.
## Dung lai anh sang, mau linh va kho hieu ung; luat nam o `war`.

const Sim := preload("res://game/flail/flail_sim.gd")
const Fx := preload("res://game/siege/fx.gd")
const Trail := preload("res://game/flail/trail.gd")
const LINKS := 26

var war: Sim
var fx: Fx
var an: EnemyView
var _an_data := BattleSim.Enemy.new()
var _an_walk := 0.0
var _an_face := 0.0
var _heads: Array[Node3D] = []
var _trails: Array[Trail] = []
var _chains: Array[MultiMesh] = []
var _roll: Array[float] = []             ## goc lac cua tung dau bua
var _skid := 0.0
var _barrels := {}
var _spin := {}                          ## id -> goc lon khi bay
var _warn: MeshInstance3D
var _warn_look: ShaderMaterial
var _last := {}
var _look := Vector3.ZERO                ## camera ngo theo An mot chut
var _whoosh := 0.0


func open(w: Sim) -> void:
	war = w
	sim = BattleSim.new({"id": 1, "gate_at": 16.0, "waves": [], "machines": [{"side": "L", "platform": 6.8}]}, {})
	var types := GameData.enemies()
	for id: String in w.data.foes:
		_enemy_scenes[id] = load("res://assets/models/%s.glb" % types[id].model)
	sim.enemy_types = types
	_build_light()
	_build_yard()
	fx = Fx.new()
	add_child(fx)
	fx.setup(camera)
	_build_an()
	_warn = _flat_ring(Vector2(2.2, 9.0), 1.0)
	_warn_look = (_warn.mesh as PlaneMesh).material
	_warn_look.set_shader_parameter("tint", RED)
	_warn_look.set_shader_parameter("ready", 1.0)
	_warn.visible = false
	fx.play("puff_a", spot(Vector2.ZERO), 0.02, 0.1)        # may nap san bo ve o khung hinh dau
	fx.burst("dust", Vector3(0, -6, 0), 0.05)


func spot(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, LANE_Y + up, p.y)


## San nam tron giua thanh tren va day man hinh.
func place_camera() -> void:
	var size := get_viewport().get_visible_rect().size
	var p := deg_to_rad(57.0)
	var up := Vector3(0, cos(p), -sin(p))
	var back := Vector3(0, sin(p), cos(p))
	var wide := tan(deg_to_rad(camera.fov * 0.5))
	var tall := wide * size.y / size.x
	var near := Vector3(0, LANE_Y, Sim.BOTTOM + 1.1)
	var far := Vector3(0, LANE_Y + 1.6, Sim.TOP + 0.4)
	var low := -0.97
	var high := 1.0 - 2.0 * (UiKit.safe_top(self) + 220.0) / size.y
	var away := ((near.dot(up) - far.dot(up)) / tall + low * near.dot(back) - high * far.dot(back)) / (low - high)
	away = maxf(away, near.dot(back) + 5.0 / wide)
	camera.rotation = Vector3(-p, 0, 0)
	_cam_home = back * away + up * (near.dot(up) - low * tall * (away - near.dot(back)))
	camera.position = _cam_home
	_env.fog_depth_begin = away + 8.0
	_env.fog_depth_end = away + 28.0


## Mot diem anh tren man hinh ung voi bao nhieu don vi san (ngang, doc).
func per_pixel() -> Vector2:
	var c := camera.unproject_position(spot(Vector2(0, 0)))
	var x := camera.unproject_position(spot(Vector2(1, 0)))
	var y := camera.unproject_position(spot(Vector2(0, 1)))
	return Vector2(1.0 / maxf(1.0, x.x - c.x), 1.0 / maxf(1.0, y.y - c.y))


func _build_yard() -> void:
	_box(Vector3(80, 0.2, 90), Vector3(0, -0.1, -14), THEMES[theme].ground)
	var z := Sim.BOTTOM + 1.0
	while z > Sim.TOP - 11.0:
		for x: float in [-3.6, -1.2, 1.2, 3.6]:
			_model("environment/stone_lane", Vector3(x, LANE_Y - 0.52, z - 1.5), Vector3(1.0, 1, 0.815))
		z -= 3.0
	_box(Vector3(9.6, LANE_Y - 0.5, 26.0), Vector3(0, (LANE_Y - 0.5) * 0.5, -7.6), Color(0.20, 0.19, 0.20))
	# phu mot lop toi mong len gach cho nen diu lai, linh va bua noi len
	var veil := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(9.6, 27.0)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color = Color(0.13, 0.12, 0.15, 0.42)
	ink.render_priority = -5
	sheet.material = ink
	veil.mesh = sheet
	veil.position = Vector3(0, LANE_Y + 0.025, -8.0)
	add_child(veil)
	for side: float in [-1.0, 1.0]:
		for i in 11:
			_model("environment/wall_segment", Vector3(side * 5.35, 0, Sim.BOTTOM + 0.4 - i * 2.42), Vector3(1, 0.86, 1), -90.0 * side)
	_model("props/war_gate", Vector3(0, LANE_Y - 0.4, Sim.TOP - 0.2), Vector3(1.05, 0.95, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var props: Array = THEMES[theme].props
	for i in 18:
		var side := -1.0 if i % 2 == 0 else 1.0
		_model("props/" + props[i % props.size()], Vector3(side * rng.randf_range(7.0, 8.2), 0, 4.0 - i * 1.25), Vector3.ONE * rng.randf_range(1.0, 1.4), rng.randf_range(0, 360))


func _flat_ring(size: Vector2, square: float) -> MeshInstance3D:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/battle/strike_ring.gdshader")
	look.set_shader_parameter("square", square)
	var q := PlaneMesh.new()
	q.size = size
	q.material = look
	var n := MeshInstance3D.new()
	n.mesh = q
	add_child(n)
	return n


func _build_an() -> void:
	_an_data.hp = 1.0
	_an_data.max_hp = 1.0
	_an_data.weight = 1.0
	_an_data.speed = 2.0
	an = EnemyView.new()
	add_child(an)
	an.setup(_an_data, {"scale": 1.12}, load("res://assets/models/characters/an.glb"))
	an.side_offset = 0.0
	for n in an.get_children():              # vong duoi chan An mau xanh, de tim ra ngay giua dam linh
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is CylinderMesh:
			var disc := (n as MeshInstance3D).mesh as CylinderMesh
			disc.top_radius = 0.62
			disc.bottom_radius = 0.62
			(disc.material as StandardMaterial3D).albedo_color = Color(0.25, 0.95, 0.95, 0.85)


func _add_ball() -> void:
	var src := _model("traps/counterweight_hammer", Vector3.ZERO)
	var h := src.find_child("Hammer", true, false) as Node3D
	h.reparent(self)
	src.queue_free()
	_heads.append(h)
	var t := Trail.new()
	add_child(t)
	_trails.append(t)
	var line := MultiMesh.new()
	line.transform_format = MultiMesh.TRANSFORM_3D
	line.mesh = _link_mesh()
	line.instance_count = LINKS
	var n := MultiMeshInstance3D.new()
	n.multimesh = line
	n.custom_aabb = AABB(Vector3(-20, -5, -30), Vector3(40, 20, 60))
	add_child(n)
	_chains.append(line)
	_roll.append(0.0)


func _say(id: String, pitch := 1.0, db := 0.0, every := 45) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -9999)) < every:
		return
	_last[id] = now
	Sfx.play(id, pitch, db)


# --- su kien
func react(ev: Dictionary) -> void:
	match ev.name:
		"spawn":
			var f: Sim.Foe = ev.foe
			var v := EnemyView.new()
			add_child(v)
			var look: Dictionary = sim.enemy_types[f.type]
			if f.boss:
				look = look.duplicate()
				look.scale = 1.5
			v.setup(f, look, _enemy_scenes[f.type])
			_views[f.id] = v
			v.position = spot(f.at, f.high)
			if f.boss:
				_say("roar", 0.8, 0.0, 0)
				shake(0.3)
		"barrel":
			var n := _model("props/barrel", spot(ev.barrel.at), Vector3.ONE * 1.25)
			for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var ring := _flat_ring(Vector2(1.7, 1.7), 0.0)
			((ring.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("tint", AMBER)
			((ring.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("ready", 1.0)
			ring.reparent(n)
			ring.position = Vector3(0, 0.05, 0)
			_barrels[ev.barrel.id] = n
			fx.burst("dust", spot(ev.barrel.at), 0.6)
		"barrel_hit":
			_say("strike", 1.5, -4.0)
		"barrel_gone":
			if _barrels.has(ev.barrel.id):
				(_barrels[ev.barrel.id] as Node3D).queue_free()
				_barrels.erase(ev.barrel.id)
		"smash":
			_smash(ev)
		"clang":
			var p := spot(ev.at, 1.0)
			fx.play("clash", p, 2.6, 0.26, {"roll": randf() * TAU})
			_say("gate", randf_range(1.5, 1.8), -5.0, 90)
			shake(0.1)
		"cracked":
			popup("VỠ GIÁP!", spot(ev.foe.at, 2.4), TEAL, 95)
			fx.burst("chips", spot(ev.foe.at, 0.8), 1.2)
			_say("snap", 1.2, -3.0, 80)
		"whip":
			_mark(ev.foe)
			fx.play("hit_teal", spot(ev.foe.at, 0.9), 1.3, 0.2, {"roll": randf() * TAU})
			_say("stab", 1.4, -8.0, 90)
		"bowl":
			_mark(ev.foe)
			fx.play("clash", spot(ev.foe.at, 0.9), 1.7, 0.22, {"roll": randf() * TAU})
			_say("strike", randf_range(1.4, 1.7), -8.0, 70)
		"kill":
			_mark(ev.foe)
		"blast":
			_blast(ev)
		"land":
			fx.burst("dust", spot(ev.foe.at), 0.4)
		"gone":
			_gone(ev.foe)
		"wind":
			(_views[ev.foe.id] as EnemyView).say("!", 0.62)
		"tell":
			(_views[ev.foe.id] as EnemyView).say("!!", 0.85)
			_say("warn", 1.0, -2.0, 0)
		"charge":
			_say("roar", 1.1, 0.0, 0)
			fx.play("gust", spot(ev.foe.at, 0.9), 4.5, 0.45, {"way": Fx.ALONG, "dir": spot(ev.foe.face) - spot(Vector2.ZERO), "start": 0.4})
		"dazed":
			(_views[ev.foe.id] as EnemyView).say("CHOÁNG", 2.2)
			if ev.wall:
				_ground_hit(ev.foe.at, 3.6)
				shake(0.4)
				_say("strike", 0.7, 2.0, 0)
		"grabbed":
			popup("GIÀNH BÚA! KÉO RA XA!", spot(war.an, 2.6), RED, 100)
			fx.play("seal", spot(ev.foe.at, 0.1), 3.4, 0.8, {"way": Fx.FLAT, "spin": 3.0})
			_say("snap", 0.8, 0.0, 0)
			_say("creak", 0.8, 0.0, 0)
		"tug_won":
			popup("GIẬT ĐƯỢC RỒI!", spot(ev.foe.at, 3.2), TEAL, 120)
			(_views[ev.foe.id] as EnemyView).say("CHOÁNG", 2.6)
			_ground_hit(ev.foe.at, 3.0)
			_say("snap", 1.1, 2.0, 0)
			shake(0.35)
		"called":
			popup("GỌI THÊM LÍNH!", spot(ev.foe.at, 3.4), RED, 105)
			_say("roar", 1.2, -2.0, 0)
		"hurt":
			fx.play("shock", spot(war.an, 0.1), 6.0, 0.4, {"way": Fx.FLAT, "start": 0.2, "tint": Color(1.0, 0.5, 0.4)})
			fx.play("clash", spot(war.an, 1.0), 3.0, 0.3, {"roll": randf() * TAU})
			an.hurt()
			shake(0.45)
			_say("hurt", 1.0, 2.0, 0)
		"combo":
			popup("×%d" % ev.n, spot(war.an, 3.0), AMBER, 130 + mini(ev.n, 40) * 3)
			_say("coin", 0.8 + minf(ev.n, 40.0) * 0.02, -2.0, 0)
		"boss_down":
			var p := spot(ev.foe.at)
			for i in 5:
				fx.play("boom", p + Vector3(randf_range(-1.2, 1.2), randf_range(0.3, 2.0), randf_range(-0.6, 0.6)), 3.6, 0.45, {"roll": randf() * TAU, "wait": i * 0.13})
			_ground_hit(ev.foe.at, 6.0)
			shake(0.6)
			_say("roar", 0.6, 3.0, 0)


func _mark(f: Sim.Foe) -> void:
	if _views.has(f.id):
		(_views[f.id] as EnemyView).hurt()


func _ground_hit(p: Vector2, size: float) -> void:
	fx.play("crack", spot(p, 0.04), size, 0.9, {"way": Fx.FLAT, "roll": randf() * TAU, "start": 0.6, "hold": 0.5})
	fx.play("shock", spot(p, 0.08), size * 1.3, 0.4, {"way": Fx.FLAT, "hold": 0.2, "start": 0.25})
	fx.burst("dust", spot(p), 1.0)
	fx.burst("chips", spot(p), 1.0)


func _smash(ev: Dictionary) -> void:
	var v: float = ev.v
	var hard := clampf((v - Sim.SOFT) / 18.0, 0.15, 1.0)
	var p := spot(ev.at, 0.9)
	_mark(ev.foe)
	fx.play("clash", p, 1.6 + 1.8 * hard, 0.24, {"roll": randf() * TAU})
	if v >= Sim.SMASH:
		fx.play("shock", spot(ev.at, 0.08), 2.2 + 2.4 * hard, 0.32, {"way": Fx.FLAT, "start": 0.3})
		fx.burst("chips", p, 0.7)
	fx.burst("dust", spot(ev.at), 0.5 + 0.4 * hard)
	shake(0.07 + 0.17 * hard)
	_say("strike", randf_range(0.85, 1.05) + 0.25 * (1.0 - hard), -6.0 + 6.0 * hard, 55)


func _blast(ev: Dictionary) -> void:
	var p := spot(ev.at)
	var r: float = ev.r
	fx.play("boom", p + Vector3(0, 0.7, 0), r * (2.3 if ev.big else 1.5), 0.45, {"roll": randf() * TAU, "hold": 0.25})
	fx.play("shock", p + Vector3(0, 0.08, 0), r * 2.2, 0.4, {"way": Fx.FLAT, "start": 0.25})
	if ev.big:
		_ground_hit(ev.at, r * 1.4)
		fx.burst("wood", p + Vector3(0, 0.5, 0), 1.2)
		fx.burst("smoke", p + Vector3(0, 0.5, 0), 1.2)
		shake(0.42)
		_say("strike", 0.6, 3.0, 60)
	else:
		_say("strike", 0.9, -5.0, 80)


func _gone(f: Sim.Foe) -> void:
	var v: EnemyView = _views.get(f.id)
	if v == null:
		return
	_views.erase(f.id)
	_spin.erase(f.id)
	v.rotation = Vector3(0, randf() * TAU, 0)
	v.position = spot(f.at)
	fx.burst("dust", v.position, 0.5)
	v.squash()


# --- moi khung hinh
func tick(delta: float, ahead: float, moving: bool) -> void:
	var on := ahead * Sim.DT if moving else 0.0
	_show_an(delta, on, moving)
	while _heads.size() < war.balls.size():
		_add_ball()
	for i in war.balls.size():
		_show_ball(i, delta, on)
	for f in war.foes:
		_show_foe(f, delta, on, moving)
	for o in war.barrels:
		if _barrels.has(o.id):
			var n: Node3D = _barrels[o.id]
			n.position = spot(o.at + (o.vel * on if o.fuse >= 0.0 else Vector2.ZERO), o.high)
			if o.fuse >= 0.0:
				n.rotation += Vector3(9.0, 0, 6.0) * delta
	var big := war.boss()
	_warn.visible = big != null and big.doing == Sim.Do.TELL
	if _warn.visible:
		var mid := big.at + big.face * 5.2
		_warn.position = spot(mid, 0.06)
		_warn.rotation.y = atan2(big.face.x, big.face.y)
	_shake = move_toward(_shake, 0.0, delta * 0.9)
	_look = _look.lerp(Vector3(war.an.x * 0.10, 0, (war.an.y + 2.0) * 0.05), 1.0 - exp(-4.0 * delta))
	camera.position = _cam_home + _look + camera.global_basis * Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.55


func hand() -> Vector3:
	return an.position + Vector3(sin(_an_face) * 0.45, 1.25, cos(_an_face) * 0.45)


func _show_an(delta: float, on: float, moving: bool) -> void:
	var speed := war.an_vel.length()
	an.position = spot(war.an + war.an_vel * on)
	_an_walk += speed * delta * 0.45
	# mat nhin theo bua, nguoi nga nguoc lai cho can voi suc keo
	var arm := war.balls[0].at - war.an
	_an_face = lerp_angle(_an_face, atan2(arm.x, arm.y), 1.0 - exp(-14.0 * delta))
	an.animate(_an_walk, camera.global_basis, moving and speed > 0.8, delta)
	an.rotation.y = _an_face
	an._model.rotation.x = -clampf(war.balls[0].vel.length() / Sim.FAST, 0.0, 1.0) * 0.38
	an._bend("RightUpperArm", -1.45)
	an._bend("LeftUpperArm", -1.25)
	an._bar.visible = false
	an.visible = war.safe <= 0.0 or fmod(war.safe, 0.16) < 0.10 or not moving
	if moving and speed > 9.0:
		_skid -= delta
		if _skid <= 0.0:
			_skid = 0.10
			fx.burst("dust", an.position, 0.28)


func _show_ball(i: int, delta: float, on: float) -> void:
	var b := war.balls[i]
	var h := _heads[i]
	var v := b.vel.length()
	var heat := clampf((v - 5.0) / (Sim.SMASH * 1.55 - 5.0), 0.0, 1.0)
	var size := 1.28 * war.head() / Sim.HEAD
	var at := spot(b.at + b.vel * on, 0.35 * size + 0.55 * clampf(v / 14.0, 0.0, 1.0))
	var grip := hand()
	# dau xich cua bua luon quay ve phia tay An
	var up := (grip - at).normalized()
	up = up.lerp(Vector3.UP, 0.25).normalized()
	_roll[i] += v * delta * 0.5
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	h.global_transform = Transform3D(Basis(side, up, side.cross(up)).rotated(up, _roll[i]).scaled(Vector3.ONE * size), at)
	_trails[i].wide = war.head() * 0.95
	_trails[i].feed(at, heat, delta)
	_draw_chain(_chains[i], grip, at + up * 0.62 * size, b.len)
	if i == 0:
		_whoosh -= delta * v
		if v > 11.0 and _whoosh <= 0.0:      # moi nua vong mot tieng gio
			_whoosh = 7.5
			_say("bolt", 0.45 + v * 0.018, -15.0 + v * 0.35, 120)
	if v > 1.0 and v < 6.0 and randf() < delta * 8.0:
		fx.burst("dust", spot(b.at), 0.3)


## Xich cang thi thang, chung thi vong xuong dat.
func _draw_chain(line: MultiMesh, from: Vector3, to: Vector3, full: float) -> void:
	var gap := from.distance_to(to)
	var sag := sqrt(maxf(0.0, full * full - gap * gap)) * 0.45
	var link := 0.2 * 1.5 * 0.72
	var n := clampi(int((gap + sag * 0.6) / link), 2, LINKS)
	line.visible_instance_count = n
	var last := from
	for i in n:
		var k := (i + 1.0) / n
		var p := from.lerp(to, k) - Vector3(0, sag * 4.0 * k * (1.0 - k), 0)
		p.y = maxf(p.y, LANE_Y + 0.08)
		var up := (last - p).normalized() if last.distance_to(p) > 0.001 else Vector3.UP
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var face := Basis(side, up, side.cross(up)) if i % 2 else Basis(side.cross(up), up, -side)
		line.set_instance_transform(i, Transform3D(face.scaled(Vector3.ONE * 1.5), (last + p) * 0.5))
		last = p


func _show_foe(f: Sim.Foe, delta: float, on: float, moving: bool) -> void:
	var v: EnemyView = _views.get(f.id)
	if v == null:
		return
	var glide := f.vel * on if f.doing in [Sim.Do.FLY, Sim.Do.CHARGE] else Vector2.ZERO
	v.position = spot(f.at + glide, maxf(0.0, f.high))
	var walk := moving and f.doing in [Sim.Do.WALK, Sim.Do.CHARGE]
	v.animate(f.walked * 1.0 + f.id * 0.37, camera.global_basis, walk, delta)
	v.rotation.y = atan2(f.face.x, f.face.y)
	match f.doing:
		Sim.Do.FLY:
			_spin[f.id] = _spin.get(f.id, 0.0) + delta * (6.0 + f.vel.length() * 0.5) * (1.0 if f.dead or f.hp < f.max_hp else 0.0)
			v.rotation.x = -_spin[f.id]
			v._bar.visible = false
		Sim.Do.WIND:
			v.rotation.x = -0.35 * (1.0 - f.left / 0.62)
		Sim.Do.TELL:
			v.rotation.x = -0.25
			v.position += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.05
		Sim.Do.CHARGE:
			v.rotation.x = 0.35
		Sim.Do.DAZE:
			v.rotation.z = sin(Time.get_ticks_msec() * 0.006) * 0.12
			v.rotation.x = 0.0
		_:
			_spin.erase(f.id)
			v.rotation.x = lerp_angle(v.rotation.x, 0.0, 1.0 - exp(-12.0 * delta))
			v.rotation.z = 0.0
