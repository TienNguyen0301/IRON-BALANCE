extends "res://game/flail/flail_view.gd"
## Canh dau tay doi: san, minh va doi thu, qua giua san, vong lua.

const Duel := preload("res://game/flail/duel_sim.gd")
const FIRE_WALL := 40

var duel: Duel
var foe: Dictionary
var rival: Wielder
var _orb: Node3D
var _orb_tex: Sprite3D
var _wall: MultiMeshInstance3D
var _rival_moons: Array[Node3D] = []
var _ice := {}
var _near := 0.0


func begin(d: Duel, f: Dictionary, arm: String) -> void:
	duel = d
	foe = f
	open(d.a.s, f.region, arm)
	for n: Node3D in _barrels.values():
		n.queue_free()
	_barrels.clear()
	rival = Wielder.new()
	add_child(rival)
	rival.tones = [Color(0.85, 0.45, 0.55), Color(1.0, 0.20, 0.12)]
	rival.setup(self, f.hero, f.outfit, f.arm, Color(1.0, 0.30, 0.24))
	_orb = Node3D.new()
	add_child(_orb)
	_orb.add_child(_flat_ring(Vector2(1.9, 1.9), 0.0))
	_orb_tex = Sprite3D.new()
	_orb_tex.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_orb_tex.pixel_size = 0.0045
	_orb_tex.position.y = 0.9
	_orb.add_child(_orb_tex)
	_orb.visible = false
	_build_wall()


func _focus() -> Vector3:
	if duel == null:
		return super._focus()
	var land := war.land
	var mid := duel.a.at.lerp(duel.b.at, 0.42)
	return Vector3(clampf(mid.x * 0.4, -1.4, 1.4), 0, clampf(mid.y + 0.6, minf(0.0, land.top - Sim.TOP), maxf(0.0, land.bottom - Sim.BOTTOM)))


## Vong lua: mot day ngon lua dung quanh san, khep lai theo luat.
func _build_wall() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.9)
	q.center_offset = Vector3(0, 0.75, 0)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ink.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	ink.albedo_texture = load(Fx.DIR % "puff_a")
	ink.albedo_color = Color(1.0, 0.36, 0.08, 0.62)
	q.material = ink
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = q
	m.instance_count = FIRE_WALL
	_wall = MultiMeshInstance3D.new()
	_wall.multimesh = m
	_wall.custom_aabb = AABB(Vector3(-20, -2, -30), Vector3(40, 10, 60))
	_wall.visible = false
	add_child(_wall)


func tick(delta: float, ahead: float, moving: bool) -> void:
	super.tick(delta, ahead, moving)
	rival.show_all(duel.b, duel.b.s.head(), false, delta, moving)
	# hai ben cang gan thi may quay cang sat
	_near = lerpf(_near, clampf(5.6 - duel.a.at.distance_to(duel.b.at) * 0.6, 0.0, 3.6), 1.0 - exp(-2.5 * delta))
	camera.position -= camera.global_basis.z * _near
	_orb.visible = not duel.orb.is_empty()
	if _orb.visible:
		_orb.position = spot(duel.orb.at, 0.05)
		_orb_tex.texture = UiKit.tex("relic/potion" if duel.orb.kind == "heal" else "arena/fury_" + String(war.kit.get("hero", "an")))
		_orb_tex.position.y = 0.95 + sin(_hum * 4.0) * 0.12
	_wall.visible = duel.clock > Duel.SHRINK
	if _wall.visible:
		for i in FIRE_WALL:
			var a := TAU * i / FIRE_WALL
			var k := 0.85 + 0.35 * sin(_hum * 9.0 + i * 2.1)
			_wall.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0, k, 1.0) * clampf(duel.ring / 5.0, 0.7, 1.4)), spot(duel.middle + Vector2.from_angle(a) * duel.ring, 0.0)))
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
		"took":
			var tone := Color(0.45, 1.0, 0.55) if ev.kind == "heal" else AMBER
			popup("HỒI MÁU!" if ev.kind == "heal" else "THÊM NỘ!", spot(ev.at, 2.6), tone, 120)
			fx.play("shock", spot(ev.at, 0.1), 4.5, 0.4, {"way": Fx.FLAT, "start": 0.1, "tint": tone})
			_say("heart" if ev.mine else "deny", 1.0, 0.0, 0)
		"burnt":
			fx.play("boom", spot(ev.at, 0.8), 1.8, 0.35, {"roll": randf() * TAU})
			_say("flame", 1.2, -4.0, 100)
		"over":
			_ground_hit(duel.b.at if ev.won else duel.a.at, 6.0)
			shake(0.6)
		_:
			super.react(ev)
