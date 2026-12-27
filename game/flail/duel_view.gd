extends "res://game/flail/flail_view.gd"
## Canh dau tay doi: san, minh va doi thu, qua giua san, vong lua.

const Duel := preload("res://game/flail/duel_sim.gd")
const Fighter := preload("res://game/flail/duel_wielder.gd")
const FIRE_WALL := 64                    ## nhieu nhat bay nhieu ngon lua, vong nho lai thi bot di

var duel: Duel
var foe: Dictionary
var rival: Fighter
var _orb: Node3D
var _orb_tex: Sprite3D
var _wall: MultiMeshInstance3D
var _burnt: MeshInstance3D               ## phan san ngoai vong lua, nhuom do cho biet la cho mat mau
var _rival_moons: Array[Node3D] = []
var _ice := {}
var _near := 0.0
const CLOSE := 3.4                       ## sat nhau thi may quay tien toi chung nay


func begin(d: Duel, f: Dictionary, arm: String) -> void:
	duel = d
	foe = f
	open(d.a.s, f.region, arm)
	for n: Node3D in _barrels.values():
		n.queue_free()
	_barrels.clear()
	rival = Fighter.new()
	add_child(rival)
	rival.tones = [Color(0.85, 0.45, 0.55), Color(1.0, 0.20, 0.12)]
	rival.setup(self, f.hero, f.outfit, f.arm, Color(1.0, 0.30, 0.24))
	_orb = Node3D.new()
	add_child(_orb)
	_flat_ring(Vector2(1.9, 1.9), 0.0).reparent(_orb, false)
	_orb_tex = Sprite3D.new()
	_orb_tex.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_orb_tex.pixel_size = 0.0045
	_orb_tex.position.y = 0.9
	_orb.add_child(_orb_tex)
	_orb.visible = false
	_build_wall()


func _build_an() -> void:
	me = Fighter.new()
	add_child(me)
	me.tones = tones
	me.setup(self, hero, outfit, weapon, Color(0.25, 0.95, 0.95, 0.85))
	an = me.body


## San dau chi rong bang mot man hinh: dat ca san vao giua phan trong duoi thanh mau. May cao thi nhin doc hon cho san day man.
func place_camera() -> void:
	super.place_camera()
	if duel == null:
		return
	var size := get_viewport().get_visible_rect().size
	var land := war.land
	var mid := spot(Vector2(0.0, (land.top + land.bottom) * 0.5))
	var p := deg_to_rad(clampf(57.0 + (size.y / size.x - 1.78) * 26.0, 52.0, 68.0))
	var wide := tan(deg_to_rad(camera.fov * 0.5))
	camera.rotation = Vector3(-p, 0, 0)
	var back := camera.global_basis.z
	var up := camera.global_basis.y
	var away := absf(land.bottom - mid.z) * cos(p) + 5.6 / wide      # mep duoi san vua be ngang
	var roof := UiKit.safe_top(self) + 230.0
	var far := spot(Vector2(0.0, land.top + 0.6), 0.6)
	var near := spot(Vector2(0.0, land.bottom - 0.6))
	_cam_home = mid + back * away
	for i in 12:                         # nhich toi khi khoang trong tren va duoi bang nhau, thieu cho thi lui ra
		camera.position = _cam_home
		var high := camera.unproject_position(far).y - roof
		var low := size.y - 40.0 - camera.unproject_position(near).y
		var one := camera.unproject_position(mid).y - camera.unproject_position(mid + up).y
		_cam_home -= up * (high - low) * 0.5 / maxf(1.0, one)
		if high + low < 0.0:
			_cam_home += back * 0.6
	_look = _focus()
	camera.position = _cam_home + _look
	away = _cam_home.distance_to(mid)
	_env.fog_depth_begin = away + 8.0
	_env.fog_depth_end = away + 28.0


## May quay theo khoang giua hai nguoi; cang gan nhau thi cang sat nen cung phai nham trung hon.
func _focus() -> Vector3:
	if duel == null:
		return super._focus()
	var land := war.land
	var here := between(duel.a.was, duel.a.at).lerp(between(duel.b.was, duel.b.at), 0.46)
	var k := _near / CLOSE
	return Vector3(clampf(here.x * lerpf(0.35, 0.72, k), -3.2, 3.2), 0, (here.y - (land.top + land.bottom) * 0.5) * 0.55 * k)


## Vong lua: mot day ngon lua dung quanh san, khep lai theo luat; ngoai vong thi mat san do ruc.
func _build_wall() -> void:
	var flame: Texture2D = load(Fx.DIR % "comet")
	var q := QuadMesh.new()              # hinh qua cau lua nam ngang, dung dung len: dau tron o duoi, duoi lua o tren
	q.size = Vector2(2.5, 1.25)
	q.center_offset = Vector3(-0.85, 0, 0)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://game/siege/fx.gdshader")
	ink.set_shader_parameter("tex", flame)
	ink.set_shader_parameter("glow", 0.35)
	ink.set_shader_parameter("power", 1.2)
	q.material = ink
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = q
	m.instance_count = FIRE_WALL
	_wall = MultiMeshInstance3D.new()
	_wall.multimesh = m
	_wall.custom_aabb = AABB(Vector3(-20, -2, -30), Vector3(40, 10, 60))
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall.visible = false
	add_child(_wall)
	var st := SurfaceTool.new()          # vanh khan: mep trong = 1, thu phong theo ban kinh vong
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var u := Vector2.from_angle(TAU * i / 48.0)
		var v := Vector2.from_angle(TAU * (i + 1) / 48.0)
		for c: Vector2 in [u, v, v * 9.0, u, v * 9.0, u * 9.0]:
			st.add_vertex(Vector3(c.x, 0, c.y))
	_burnt = MeshInstance3D.new()
	_burnt.mesh = st.commit()
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	red.albedo_color = Color(0.95, 0.16, 0.04, 0.0)
	_burnt.material_override = red
	_burnt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burnt.visible = false
	add_child(_burnt)


func _show_wall() -> void:
	_wall.visible = duel.clock > Duel.SHRINK
	_burnt.visible = _wall.visible
	if not _wall.visible:
		return
	var n := clampi(ceili(duel.ring * TAU / 0.75), 20, FIRE_WALL)
	_wall.multimesh.visible_instance_count = n
	var rise := clampf((duel.clock - Duel.SHRINK) / 0.8, 0.05, 1.0)      # lua boc len tu mat dat
	var up := (Vector3.UP * 0.75 + camera.global_basis.y * 0.5).normalized()
	var side := camera.global_basis.x
	for i in n:
		var a := TAU * i / n
		var k := rise * (0.72 + 0.20 * sin(_hum * 9.0 + i * 2.1) + 0.10 * sin(_hum * 17.0 + i * 4.7))
		_wall.multimesh.set_instance_transform(i, Transform3D(Basis(-up * k * 1.1, side * (0.85 if i % 2 else -0.85), side.cross(up)), spot(duel.middle + Vector2.from_angle(a) * duel.ring, 0.25)))
	_burnt.position = spot(duel.middle, 0.05)
	_burnt.scale = Vector3(duel.ring, 1.0, duel.ring)
	(_burnt.material_override as StandardMaterial3D).albedo_color.a = rise * (0.30 + 0.06 * sin(_hum * 5.0))


func tick(delta: float, ahead: float, moving: bool) -> void:
	super.tick(delta, ahead, moving)
	rival.show_all(duel.b, duel.b.s.head(), false, delta, moving)
	# hai ben cang gan thi may quay cang sat
	_near = lerpf(_near, 0.0 if duel.done else clampf(5.6 - duel.a.at.distance_to(duel.b.at) * 0.6, 0.0, CLOSE), 1.0 - exp(-(6.0 if duel.done else 2.5) * delta))
	camera.position -= camera.global_basis.z * _near
	_orb.visible = not duel.orb.is_empty()
	if _orb.visible:
		_orb.position = spot(duel.orb.at, 0.05)
		_orb_tex.texture = UiKit.tex("relic/potion" if duel.orb.kind == "heal" else "arena/fury_" + String(war.kit.get("hero", "an")))
		_orb_tex.position.y = 0.95 + sin(_hum * 4.0) * 0.12
	_show_wall()
	for x: Duel.Fighter in [duel.a, duel.b]:
		var body: EnemyView = me.body if x == duel.a else rival.body
		_frozen(body, x.cold > 0.0)


func _frozen(body: EnemyView, on: bool) -> void:
	if _ice.get(body, false) == on:
		return
	_ice[body] = on
	var ink: StandardMaterial3D = null
	if on:
		ink = StandardMaterial3D.new()
		ink.albedo_color = Color(0.62, 0.90, 1.0, 0.62)
		ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ink.emission_enabled = true
		ink.emission = Color(0.20, 0.45, 0.65)
	for m: MeshInstance3D in body._model.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = ink


func _show_moon() -> void:
	super._show_moon()
	if rival == null:
		return
	var mine := _moons
	var keep_war := war
	var keep_me := me
	_moons = _rival_moons                # cung mot cach ve, chi doi nguoi
	war = duel.b.s
	me = rival
	super._show_moon()
	_rival_moons = _moons
	_moons = mine
	war = keep_war
	me = keep_me


func react(ev: Dictionary) -> void:
	match ev.name:
		"strike":
			var hard: bool = ev.v >= Sim.SMASH
			var p := spot(ev.at, 0.9)
			fx.play("clash", p, 2.6 + ev.v * 0.09, 0.26, {"roll": randf() * TAU})
			fx.play("shock", spot(ev.at, 0.1), 2.0 + ev.v * 0.14, 0.32, {"way": Fx.FLAT, "start": 0.2})
			fx.burst("sparks", p, 1.0 if hard else 0.5)
			popup(str(ev.hurt), spot(ev.at, 2.4) + Vector3(randf_range(-0.4, 0.4), 0, 0), AMBER if ev.mine else RED, 150 if hard else 110)
			_punch += (ev.way as Vector2) * (0.30 if hard else 0.12)
			shake(0.30 if hard else 0.14)
			_say("slam" if hard else "strike", randf_range(0.9, 1.1), 2.0, 40)
		"clash":
			var p := spot(ev.at, 0.9)
			fx.play("clash", p, 2.4 + ev.v * 0.06, 0.28, {"roll": randf() * TAU})
			fx.burst("sparks", p, 1.3)
			_say("plate", randf_range(1.1, 1.35), 0.0, 70)
			shake(minf(0.3, ev.v * 0.012))
		"ouch":
			(me if ev.mine else rival).body.hurt()
			if ev.mine:
				_say("hurt", 1.0, 0.0, 120)
		"dodge":
			popup("NÉ!", spot(ev.at, 2.8), Color(0.80, 0.62, 1.0), 120)
			for i in 5:
				fx.play("puff_a", spot(ev.at + Vector2.from_angle(i * TAU / 5.0) * 0.5, 0.8), 1.5, 0.45, {"tint": Color(0.62, 0.42, 0.95), "roll": i * 1.3})
			_say("leap", 1.6, -2.0, 0)
		"iced":
			popup("ĐÓNG BĂNG!", spot(ev.at, 2.8), Color(0.62, 0.90, 1.0), 120)
			_say("ice", 1.0, 2.0, 0)
		"orb":
			fx.play("seal", spot(duel.orb.at, 0.1), 4.0, 0.7, {"way": Fx.FLAT, "spin": 3.0})
			_say("ready", 1.2, -4.0, 0)
		"block":
			popup("CHẶN ĐÒN!", spot(ev.at, 2.8), TEAL, 120)
			fx.play("seal", spot(ev.at, 0.1), 3.0, 0.6, {"way": Fx.FLAT, "spin": 3.0})
			_say("plate", 1.3, -2.0, 0)
		"healed":
			if ev.hp > 0:
				popup("+%d" % ev.hp, spot(ev.at, 2.9), Color(0.45, 1.0, 0.55), 140)
			fx.play("beam", spot(ev.at), 2.0, 0.6, {"way": Fx.STAND, "tint": Color(0.55, 1.0, 0.6)})
		"took":
			var tone := Color(0.45, 1.0, 0.55) if ev.kind == "heal" else AMBER
			if ev.kind != "heal":        # hoi mau da co so rieng
				popup("THÊM NỘ!", spot(ev.at, 2.6), tone, 120)
			fx.play("shock", spot(ev.at, 0.1), 4.5, 0.4, {"way": Fx.FLAT, "start": 0.1, "tint": tone})
			_say("heart" if ev.mine else "deny", 1.0, 0.0, 0)
		"burnt":
			fx.play("boom", spot(ev.at, 0.8), 1.8, 0.35, {"roll": randf() * TAU})
			_say("flame", 1.2, -4.0, 100)
		"over":
			_end(ev)
		_:
			super.react(ev)


## Phan thang thua: nguoi thua bi hat vang, cham dat thi rung san; nguoi thang nhun nhay. Het gio thi khong ai nga.
func _end(ev: Dictionary) -> void:
	var y: Duel.Fighter = duel.b if ev.won else duel.a
	var x := duel.other(y)
	var loser: Fighter = rival if ev.won else me
	var winner: Fighter = me if ev.won else rival
	if ev.how == "time":
		winner.cheer()
		return
	for n in get_children():             # luc cham lai so cu treo lo lung che mat canh: don het
		if n is Label3D:
			(n as Label3D).visible = false
	var way := y.shove.normalized()
	var fall := y.at + way * minf(y.shove.length() / 4.5, 3.0)       # cho se roi xuong: nam theo huong trong, khong dam dau vao tuong
	loser.fling(duel.open_way(fall, way, 1.8) if way != Vector2.ZERO else Vector2.ZERO, 1.25 if way != Vector2.ZERO else 0.25)
	if ev.how == "both":                 # hai ben cung guc: ca hai cung nam
		winner.fling(-way, 0.8)
	loser.landed.connect(func() -> void:
		_ground_hit(y.at, 3.6)
		fx.burst("dust", spot(y.at, 0.2), 1.4)
		shake(0.4)
		_say("quake", 1.15, 1.0, 0)
		if ev.how == "ko":
			winner.cheer())
	var aim := y.at.lerp(x.at, 0.25) + way
	aim.y = clampf(aim.y, war.land.top + 2.0, war.land.bottom - 3.4)      # sat mep duoi thi ngam lui vao, khong quay toan tuong
	finale(aim, 3.0)
	var p := spot(y.at, 0.9)
	fx.play("clash", p, 7.0, 0.30, {"roll": randf() * TAU, "near": 1.5})
	fx.play("shock", spot(y.at, 0.1), 7.5, 0.42, {"way": Fx.FLAT, "start": 0.15})
	fx.burst("sparks", p, 2.0)
	fx.burst("chips", p, 1.2)
	shake(0.6)
	_say("slam", 0.8, 4.0, 0)


## Chu bay luon nam gon trong man hinh, khong bi cat o mep.
func popup(text: String, at: Vector3, color: Color, size := 150) -> void:
	if duel != null:
		var wide := get_viewport().get_visible_rect().size.x
		var one := absf(camera.unproject_position(at + camera.global_basis.x).x - camera.unproject_position(at).x)
		var half := minf(wide * 0.48, text.length() * 0.31 * 0.0065 * size * one + 60.0)
		var p := camera.unproject_position(at)
		at += camera.global_basis.x * (clampf(p.x, half, wide - half) - p.x) / maxf(1.0, one)
		at -= camera.global_basis.y * maxf(0.0, UiKit.safe_top(self) + 400.0 - p.y) / maxf(1.0, one)      # chu con bay len mot doan nua, dung chui duoi thanh tren
	super.popup(text, at, color, size)
