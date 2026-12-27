extends BattleView
## Canh che do Bua Xich: san da co tuong hai ben, An keo bua xich, dam linh, thung than.
## Dung lai anh sang, mau linh va kho hieu ung; luat nam o `war`.

const Sim := preload("res://game/flail/flail_sim.gd")
const Fx := preload("res://game/siege/fx.gd")
const Trail := preload("res://game/flail/trail.gd")
const LINKS := 26
const FIRE := Color(1.0, 0.45, 0.14)
## Linh dung lai hinh cua linh khac, them do cam tay
const LOOKS := {"bomber": {"like": "runner", "name": "Lính ôm thùng"}, "stoker": {"like": "foot", "name": "Lính ném than", "weapon": "props/overseer_shovel"}}
## Dau bua: [model, ten nut, thu phong, chinh tam, lat nguoc]
const HEADS := {
	"hammer": ["traps/counterweight_hammer", "Hammer", 1.28, Vector3.ZERO, false],
	"mace": ["props/captain_mace", "Body", 1.75, Vector3(0, -0.62, 0), true],
	"gear": ["props/big_gear", "Gear", 1.0, Vector3.ZERO, false],
	"furnace": ["props/furnace", "Body", 0.72, Vector3(0, -1.1, 0), false],
}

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
var _last := {}
var _look := Vector3.ZERO                ## camera ngo theo An mot chut
var _whoosh := 0.0
var weapon := "hammer"
var _rings: Array[MeshInstance3D] = []   ## vong bao nguy hiem, dung lai moi khung
var _lanes: Array[MeshInstance3D] = []   ## duong huc
var _traps: Array = []                   ## [bay, phan dong, vat lieu vong]
var _coals := {}
var _pools := {}
var _picks := {}
var _coal_mesh: SphereMesh
var _find: Label3D                       ## "NHAT BUA!" tren qua bua bi dut xich
var _find_ring: MeshInstance3D


func open(w: Sim, region := 0, arm := "hammer") -> void:
	war = w
	theme = region
	weapon = arm
	sim = BattleSim.new({"id": 1, "gate_at": 16.0, "waves": [], "machines": [{"side": "L", "platform": 6.8}]}, {})
	var types := GameData.enemies()
	for id: String in LOOKS:
		types[id] = (types[LOOKS[id].like] as Dictionary).duplicate()
		types[id].merge(LOOKS[id], true)
	for id: String in _needed():
		_enemy_scenes[id] = load("res://assets/models/%s.glb" % types[id].model)
	sim.enemy_types = types
	_build_light()
	_build_yard()
	fx = Fx.new()
	add_child(fx)
	fx.setup(camera)
	_build_an()
	for i in 14:
		_rings.append(_danger(Vector2(2, 2), 0.0))
	for i in 4:
		_lanes.append(_danger(Vector2(2.2, 11.0), 1.0))
	_coal_mesh = SphereMesh.new()
	_coal_mesh.radius = 0.32
	_coal_mesh.height = 0.6
	_coal_mesh.radial_segments = 10
	_coal_mesh.rings = 5
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.0, 0.52, 0.16)
	_coal_mesh.material = hot
	for o in war.traps:
		_build_floor_trap(o)
	_find = Label3D.new()
	_find.text = "NHẶT BÚA!"
	_find.font_size = 120
	_find.outline_size = 40
	_find.pixel_size = 0.006
	_find.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_find.no_depth_test = true
	_find.modulate = TEAL
	_find.outline_modulate = Color(0.08, 0.07, 0.09)
	_find.visible = false
	add_child(_find)
	_find_ring = _danger(Vector2(3.0, 3.0), 0.0)
	((_find_ring.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("tint", TEAL)
	fx.play("puff_a", spot(Vector2.ZERO), 0.02, 0.1)        # may nap san bo ve o khung hinh dau
	fx.burst("dust", Vector3(0, -6, 0), 0.05)


## Chi nap mau linh se gap trong man (vo tan thi nap het).
func _needed() -> Array:
	if war.endless():
		return war.data.foes.keys()
	var out := {}
	for w: Dictionary in war.data.waves:
		for g: Dictionary in w.groups:
			out[g.type] = true
			for c: Array in war.data.foes[g.type].get("summon", []):
				out[c[0]] = true
	return out.keys()


func _danger(size: Vector2, square: float) -> MeshInstance3D:
	var n := _flat_ring(size, square)
	var look := (n.mesh as PlaneMesh).material as ShaderMaterial
	look.set_shader_parameter("tint", RED)
	look.set_shader_parameter("ready", 1.0)
	n.visible = false
	return n


func _build_floor_trap(o: Sim.Trap) -> void:
	var ring := _danger(Vector2.ONE * Sim.Trap.R * 2.1, 1.0 if o.kind == "spikes" else 0.0)
	ring.position = spot(o.at, 0.07)
	ring.visible = true
	var part: Node3D = null
	if o.kind == "spikes":
		var n := _model("traps/spike_trap", spot(o.at, -0.86), Vector3(0.94, 1.0, 0.94))
		part = n.find_child("Spikes", true, false)
	else:
		var hole := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = Sim.Trap.R * 0.86
		disc.bottom_radius = disc.top_radius
		disc.height = 0.05
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color = Color(0.16, 0.07, 0.05)
		disc.material = ink
		hole.mesh = disc
		hole.position = spot(o.at, 0.035)
		add_child(hole)
		part = hole
	_traps.append([o, part, (ring.mesh as PlaneMesh).material, part.position.y])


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
			_model("environment/" + ("furnace_lane" if theme == 2 and absf(x) > 3.0 else "stone_lane"), Vector3(x, LANE_Y - 0.52, z - 1.5), Vector3(1.0, 1, 0.815))
		z -= 3.0
	_box(Vector3(9.6, LANE_Y - 0.5, 26.0), Vector3(0, (LANE_Y - 0.5) * 0.5, -7.6), Color(0.20, 0.19, 0.20))
	# phu mot lop toi mong len gach cho nen diu lai, linh va bua noi len
	var veil := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(9.6, 27.0)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color = [Color(0.13, 0.12, 0.15, 0.42), Color(0.10, 0.12, 0.20, 0.46), Color(0.16, 0.09, 0.08, 0.52)][theme]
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
	var look: Array = HEADS[weapon]
	var src := _model(look[0], Vector3.ZERO)
	var part := src.find_child(look[1], true, false) as Node3D
	var h := Node3D.new()
	add_child(h)
	part.owner = null
	part.get_parent().remove_child(part)
	h.add_child(part)
	part.transform = Transform3D(Basis.from_scale(Vector3.ONE * look[2] / 1.28), look[3] * look[2] / 1.28)
	if look[4]:                          # chuy: can quay ve phia tay An
		part.transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO) * part.transform
	for m in h.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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
				look.scale = f.def.get("scale", 1.5)
			v.setup(f, look, _enemy_scenes[f.type])
			_views[f.id] = v
			if war.foes.size() > 16 and f.weight < 2.0:      # dong qua thi linh nho chi con vong duoi chan, may do nang
				for m: MeshInstance3D in v._model.find_children("*", "MeshInstance3D", true, false):
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if f.bomb:
				var keg := _model("props/barrel", Vector3(0, 1.75, 0.1), Vector3.ONE * 0.72, 0.0, v)
				keg.rotation.z = PI * 0.5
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
		"leap":
			_say("bolt", 0.5, 0.0, 0)
			fx.burst("dust", spot(ev.foe.at), 1.4)
		"whirl":
			_say("fling", 0.8, 0.0, 0)
			(_views[ev.foe.id] as EnemyView).say("TRÁNH RA!", 1.6)
		"pound":
			_ground_hit(ev.foe.at, ev.r * 1.7)
			fx.play("shock", spot(ev.foe.at, 0.1), ev.r * 2.3, 0.45, {"way": Fx.FLAT, "start": 0.2, "tint": Color(1.0, 0.7, 0.45)})
			shake(0.5)
			_say("strike", 0.55, 3.0, 0)
		"plate":
			popup("VỠ GIÁP! CÒN %d" % ev.left if ev.left > 0 else "HẾT GIÁP! ĐẬP ĐI!", spot(ev.foe.at, 3.4), TEAL, 115)
			fx.burst("chips", spot(ev.foe.at, 1.4), 2.0)
			fx.play("clash", spot(ev.foe.at, 1.4), 4.0, 0.3, {"roll": randf() * TAU})
			_mark(ev.foe)
			_say("snap", 0.9, 2.0, 0)
			shake(0.35)
		"lob":
			_say("fling", 1.2, -4.0, 80)
		"shot":
			fx.play("boom", spot(ev.at, 0.4), ev.r * 1.9, 0.4, {"roll": randf() * TAU, "hold": 0.2})
			fx.play("crack", spot(ev.at, 0.04), ev.r * 2.0, 0.8, {"way": Fx.FLAT, "roll": randf() * TAU, "hold": 0.4})
			_say("strike", 1.1, -5.0, 90)
			shake(0.12)
		"trap":
			var o: Sim.Trap = ev.trap
			if o.kind == "spikes":
				_say("stab", 0.9, -8.0, 200)
				fx.burst("dust", spot(o.at), 0.6)
			else:
				for k in 3:                  # cot lua: ba qua lua noi nhau boc len
					fx.play("boom", spot(o.at, 0.5), 2.5 - k * 0.45, 0.5, {"roll": randf() * TAU, "hold": 0.35, "wait": k * 0.07, "to": spot(o.at, 1.0 + k * 1.1)})
				_say("fling", 0.6, -9.0, 200)
		"sawing":
			(_views[ev.foe.id] as EnemyView).say("CƯA XÍCH!", 0.9)
			_say("creak", 1.3, -4.0, 150)
		"snapped":
			popup("ĐỨT XÍCH!", spot(war.an, 2.8), RED, 140)
			fx.play("clash", spot(ev.at, 0.8), 2.6, 0.3, {"roll": randf() * TAU})
			_say("snap", 0.8, 3.0, 0)
			shake(0.3)
		"mended":
			popup("NỐI LẠI RỒI!", spot(ev.at, 2.2), TEAL, 110)
			_say("repair", 1.2, 0.0, 0)
		"picked":
			if ev.kind == "heart":
				popup("+1 TIM", spot(war.an, 2.8), Color(1.0, 0.5, 0.45), 120)
				_say("repair", 1.3, 0.0, 0)
			else:
				_say("coin", 1.4, -9.0, 60)
		"slam":
			var c := spot(ev.at)
			for i in 6:
				fx.play("boom", c + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0) * 2.4 + Vector3(0, 0.5, 0), 2.8, 0.45, {"roll": randf() * TAU, "wait": 0.03 * i})
			_ground_hit(ev.at, Sim.SLAM_R * 1.9)
			fx.play("shock", c + Vector3(0, 0.1, 0), Sim.SLAM_R * 2.5, 0.5, {"way": Fx.FLAT, "start": 0.15, "hold": 0.3})
			popup("NỆN!", spot(ev.at, 3.4), AMBER, 190)
			shake(0.7)
			_say("strike", 0.45, 5.0, 0)
			_say("roar", 1.5, -6.0, 0)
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
	_show_dangers(delta)
	_show_things(delta)
	_shake = move_toward(_shake, 0.0, delta * 0.9)
	_look = _look.lerp(Vector3(war.an.x * 0.10, 0, (war.an.y + 2.0) * 0.05), 1.0 - exp(-4.0 * delta))
	camera.position = _cam_home + _look + camera.global_basis * Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.55


## Vong do va duong huc: ve lai theo luat moi khung.
func _show_dangers(delta: float) -> void:
	var list := war.warnings()
	for i in _rings.size():
		var n := _rings[i]
		n.visible = i < list.size()
		if n.visible:
			n.position = spot(list[i][0], 0.06 + i * 0.002)
			n.scale = Vector3.ONE * float(list[i][1]) * (1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.02))
			((n.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("tint", RED.lerp(Color(1.0, 0.85, 0.3), 0.6 * (1.0 - float(list[i][2]))))
	var k := 0
	for f in war.foes:
		if f.doing == Sim.Do.TELL and f.move == "charge" and k < _lanes.size():
			_lanes[k].visible = true
			_lanes[k].position = spot(f.at + f.face * 6.0, 0.06)
			_lanes[k].rotation.y = atan2(f.face.x, f.face.y)
			_lanes[k].scale.x = f.size + 0.35
			k += 1
	for i in range(k, _lanes.size()):
		_lanes[i].visible = false
	for t: Array in _traps:
		var o: Sim.Trap = t[0]
		var w := o.warning()
		(t[2] as ShaderMaterial).set_shader_parameter("tint", Color(RED, 1.0) if w > 0.0 or o.hot() else Color(0.75, 0.62, 0.45, 0.4))
		if o.kind == "spikes":
			var want := 0.55 if o.hot() else -0.42 + 0.12 * w
			t[1].position.y = lerpf(t[1].position.y, t[3] + want, 1.0 - exp(-30.0 * delta))
		else:
			var ink := ((t[1] as MeshInstance3D).mesh as CylinderMesh).material as StandardMaterial3D
			ink.albedo_color = Color(0.16, 0.07, 0.05).lerp(FIRE, 1.0 if o.hot() else w)


## Than bay, vung chay, do roi, bua bi dut.
func _show_things(delta: float) -> void:
	var live := {}
	for s in war.shots:
		live[s.id] = true
		if not _coals.has(s.id):
			var m := MeshInstance3D.new()
			m.mesh = _coal_mesh
			add_child(m)
			_coals[s.id] = m
		var k := 1.0 - s.left / s.full
		_coals[s.id].position = spot(s.from.lerp(s.at, k), 1.2 * (1.0 - k) + sin(k * PI) * 5.0)
	_sweep(_coals, live)
	live = {}
	for p in war.pools:
		live[p.id] = true
		if not _pools.has(p.id):
			var n := _danger(Vector2.ONE * p.r * 2.0, 0.0)
			((n.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("tint", FIRE)
			n.visible = true
			n.position = spot(p.at, 0.05)
			_pools[p.id] = n
		if randf() < delta * 7.0:
			fx.play("boom", spot(p.at + Vector2.from_angle(randf() * TAU) * randf() * p.r * 0.7, 0.35), 0.9, 0.35, {"roll": randf() * TAU})
	_sweep(_pools, live)
	live = {}
	for o in war.picks:
		live[o.id] = true
		if not _picks.has(o.id):
			var s := Sprite3D.new()
			s.texture = UiKit.tex("heart" if o.kind == "heart" else "icon_iron")
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.pixel_size = (1.15 if o.kind == "heart" else 0.8) / s.texture.get_width()
			s.no_depth_test = true
			s.render_priority = 3
			add_child(s)
			_picks[o.id] = s
		_picks[o.id].position = spot(o.at, 0.7 + 0.15 * sin(o.age * 5.0) + maxf(0.0, 0.35 - o.age) * 4.0)
	_sweep(_picks, live)
	var lost: Sim.Ball = null
	for b in war.balls:
		if b.loose:
			lost = b
	_find.visible = lost != null
	_find_ring.visible = lost != null
	if lost:
		_find.position = spot(lost.at, 2.2 + 0.2 * sin(Time.get_ticks_msec() * 0.01))
		_find_ring.position = spot(lost.at, 0.08)


func _sweep(all: Dictionary, live: Dictionary) -> void:
	for id: int in all.keys():
		if not live.has(id):
			(all[id] as Node).queue_free()
			all.erase(id)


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
	if b.loose:                          # dut xich: con lai mot doan ngan tren tay
		_draw_chain(_chains[i], grip, grip + Vector3(0.3, -1.0, 0.2), 1.2)
	else:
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
	if f.haste > 0.0 and moving and randf() < delta * 1.5:
		fx.burst("dust", v.position, 0.25)
	match f.doing:
		Sim.Do.WHIRL:
			_spin[f.id] = _spin.get(f.id, 0.0) + delta * 17.0
			v.rotation.y = _spin[f.id]
			if randf() < delta * 9.0:
				fx.play("slash", spot(f.at, 1.1), 3.6, 0.2, {"way": Fx.FLAT, "roll": _spin[f.id]})
		Sim.Do.LEAP:
			v.rotation.x = 0.3
		Sim.Do.CUT:
			v.rotation.x = 0.3 + sin(Time.get_ticks_msec() * 0.04) * 0.12
		Sim.Do.FLY:
			_spin[f.id] = _spin.get(f.id, 0.0) + delta * (6.0 + f.vel.length() * 0.5) * (1.0 if f.dead or f.hp < f.max_hp else 0.0)
			v.rotation.x = -_spin[f.id]
			v._bar.visible = false
		Sim.Do.WIND:
			v.rotation.x = -0.35 * (1.0 - f.left / f.full)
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
