extends BattleView
## Canh che do Thu Thanh. Dung lai anh sang, duong, tuong, bui va hieu ung cua BattleView;
## `sim` cua lop cha chi la khung kich thuoc (do dai duong, khoang ho cho san), luat nam o `war`.

const Sim := preload("res://game/siege/siege_sim.gd")
const TrapView := preload("res://game/siege/trap_view.gd")
const PAD_X := 3.72

var war: Sim
var traps: Array[TrapView] = []
var ghost: TrapView                      ## bay dang cam tren tay
var ghost_from := -1
var _marks: Array[ShaderMaterial] = []
var _mark_nodes: Array[MeshInstance3D] = []
var _range: MeshInstance3D
var _range_look: ShaderMaterial
var _decks: Array[Node3D] = []
var _deck_glow: ShaderMaterial
var _deck_ring: MeshInstance3D
var _deck_up := 0.0
var _link: Mesh
var _last := {}                          ## tieng -> luc phat gan nhat
var _cages := {}                         ## id dich -> be dang nhot


func open(w: Sim) -> void:
	war = w
	sim = BattleSim.new({"id": int(w.level.theme) * 10 + 1, "gate_at": Sim.GATE, "waves": [], "machines": [{"side": "L", "platform": Sim.PLATE}]}, w.data.foes)
	var types := GameData.enemies()
	for id: String in w.data.foes:
		_enemy_scenes[id] = load("res://assets/models/%s.glb" % types[id].model)
	sim.enemy_types = types
	theme = int(w.level.theme)
	_link = _link_mesh()
	traps.resize(Sim.PADS)
	_build_light()
	_build_road()
	_build_gate()
	_build_pads()
	_build_decks()
	_build_scenery()
	for i in 6:
		_dust.append(_make_dust())


func pad_at(pad: int) -> Vector3:
	return Vector3(PAD_X * (pad % 2 * 2 - 1), LANE_Y, z_of(Sim.row_s(pad)))


func at(e: BattleSim.Enemy, up := 0.0) -> Vector3:
	return Vector3(LANE_X * (e.lane * 2 - 1), LANE_Y + up, z_of(e.s))


## Ca con duong nam giua thanh tren va bang dieu khien.
func place_camera() -> void:
	var size := get_viewport().get_visible_rect().size
	var p := deg_to_rad(58.0)
	var up := Vector3(0, cos(p), -sin(p))
	var back := Vector3(0, sin(p), cos(p))
	var wide := tan(deg_to_rad(camera.fov * 0.5))
	var tall := wide * size.y / size.x
	var near := Vector3(0, LANE_Y, z_of(Sim.GATE) + 0.2)
	var far := Vector3(0, LANE_Y + 1.0, z_of(1.6))
	var low := 1.0 - 2.0 * 0.735
	var high := 1.0 - 2.0 * (UiKit.safe_top(self) + 230.0) / size.y
	var away := ((near.dot(up) - far.dot(up)) / tall + low * near.dot(back) - high * far.dot(back)) / (low - high)
	away = maxf(away, near.dot(back) + 5.05 / wide)
	camera.rotation = Vector3(-p, 0, 0)
	camera.v_offset = 0.0
	_cam_home = back * away + up * (near.dot(up) - low * tall * (away - near.dot(back)))
	camera.position = _cam_home
	_env.fog_depth_begin = away + 6.0
	_env.fog_depth_end = away + 26.0


func _build_gate() -> void:
	var gate := _model("environment/fortress_gate", Vector3(0, -1.25, z_of(sim.gate_at) + 0.9), Vector3(1.15, 1, 1), 180.0)
	for n: String in ["Door_Left", "Door_Right"]:
		_doors.append(gate.find_child(n, true, false))
	var top := z_of(0.6)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(2.4, LANE_Y - 0.5, 4.0 - top), Vector3(side * 3.75, (LANE_Y - 0.5) * 0.5, (4.0 + top) * 0.5), Color(0.20, 0.19, 0.20))
		for i in 6:
			_model("environment/stone_lane", Vector3(side * 3.75, LANE_Y - 0.52, 4.0 - 1.36 - i * 2.72), Vector3(1, 1, 0.74))
	_model("characters/an", Vector3(3.6, LANE_Y, 3.4), Vector3.ONE * 1.1, 160.0)
	_model("characters/linh", Vector3(-3.6, LANE_Y, 3.4), Vector3.ONE * 1.1, 200.0)


func _ring_node(size: Vector2, square := 1.0) -> MeshInstance3D:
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


func _build_pads() -> void:
	for i in Sim.PADS:
		var n := _ring_node(Vector2(2.05, 2.2))
		n.position = pad_at(i) + Vector3(0, 0.06, 0)
		_mark_nodes.append(n)
		_marks.append((n.mesh as PlaneMesh).material)
	_range = _ring_node(Vector2(4.8, 4.0))
	_range_look = (_range.mesh as PlaneMesh).material
	_range.visible = false


func _build_decks() -> void:
	var src := _model("mechanisms/paired_balance_platform", Vector3.ZERO)
	for n: String in ["Platform_Right", "Platform_Left"]:
		var deck := src.find_child(n, true, false) as Node3D
		for c in deck.get_children():
			if c is Node3D:
				(c as Node3D).visible = false
		deck.reparent(self)
		deck.scale = Vector3.ONE * FRAME.x
		_decks.append(deck)
	src.queue_free()
	_deck_ring = _ring_node(Vector2(4.9, Sim.FLING_REACH * 2.0))
	_deck_ring.position = Vector3(0, LANE_Y + 0.07, z_of(Sim.PLATE))
	_deck_glow = (_deck_ring.mesh as PlaneMesh).material


# --- keo bay
func new_trap(kind: String, level: int, pad: int) -> TrapView:
	var t := TrapView.new()
	add_child(t)
	t.setup(kind, level, pad % 2 if pad >= 0 else 0, _link)
	if pad >= 0:
		t.position = pad_at(pad)
	return t


func lift(kind: String, level: int, from := -1) -> void:
	drop()
	ghost_from = from
	ghost = new_trap(kind, level, from)
	ghost.pop()
	if from >= 0:
		traps[from].visible = false


func drop() -> void:
	if ghost:
		ghost.queue_free()
		ghost = null
	if ghost_from >= 0 and traps[ghost_from]:
		traps[ghost_from].visible = true
	ghost_from = -1
	_range.visible = false


## Ngon tay o `point`: tra ve be gan nhat, hoac -1 khi o xa moi be.
func pad_near(point: Vector2, limit := 170.0) -> int:
	var best := -1
	for i in Sim.PADS:
		var d := camera.unproject_position(pad_at(i) + Vector3(0, 0.5, 0)).distance_to(point)
		if d < limit:
			limit = d
			best = i
	return best


func carry(point: Vector2, pad: int, good: bool) -> void:
	var from := camera.project_ray_origin(point)
	var dir := camera.project_ray_normal(point)
	var spot := from + dir * ((LANE_Y + 0.8 - from.y) / dir.y)
	if pad >= 0 and good:
		spot = pad_at(pad) + Vector3(0, 0.55, 0)
		if ghost.side != pad % 2:
			ghost.turn(pad % 2)
	ghost.position = ghost.position.lerp(spot, 0.45) if ghost.position != Vector3.ZERO else spot
	show_range(ghost.kind, pad if good else -1)


func show_range(kind: String, pad: int) -> void:
	_range.visible = pad >= 0
	if pad < 0:
		return
	var own: bool = war.spec(kind).get("own_lane", false)
	var a := maxf(0.4, Sim.row_s(pad) - war.reach(kind))
	var b := minf(Sim.GATE, Sim.row_s(pad) + war.reach(kind))
	(_range.mesh as PlaneMesh).size = Vector2(2.4 if own else 4.8, b - a)
	_range.position = Vector3(LANE_X * (pad % 2 * 2 - 1) if own else 0.0, LANE_Y + 0.09, z_of((a + b) * 0.5))
	_range_look.set_shader_parameter("tint", AMBER)
	_range_look.set_shader_parameter("ready", 1.0)


# --- su kien
func _say(id: String, pitch := 1.0, volume := 0.0, gap := 90) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -9999)) < gap:
		return
	_last[id] = now
	Sfx.play(id, pitch, volume)


func react(ev: Dictionary) -> void:
	match ev.name:
		"spawn":
			var e: BattleSim.Enemy = ev.enemy
			var v := EnemyView.new()
			add_child(v)
			v.setup(e, sim.enemy_types[e.type], _enemy_scenes[e.type])
			v.scale = Vector3.ONE * (0.95 if not e.boss else 1.15)
			if not e.boss:
				# dong linh: da co vong do duoi chan, bo bong do de dien thoai do nang
				for m: GeometryInstance3D in v.find_children("*", "MeshInstance3D", true, false):
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				v.side_offset = ((e.id * 37) % 7 - 3) * 0.17
			_views[e.id] = v
			if e.boss:
				_say("roar")
				shake(0.12)
		"placed":
			traps[ev.pad] = new_trap(war.pads[ev.pad].kind, 1, ev.pad)
			traps[ev.pad].pop()
			puff(pad_at(ev.pad) + Vector3(0, 0.1, 0))
			_say("drop", 1.1)
		"merged":
			_refresh()
			traps[ev.pad].pop(true)
			flash("ring_teal", pad_at(ev.pad) + Vector3(0, 1.0, 0), 5.0, 0.45)
			flash("star", pad_at(ev.pad) + Vector3(0, 1.4, 0), 3.4, 0.5)
			popup("CẤP %d!" % ev.level, pad_at(ev.pad) + Vector3(0, 2.0, 0), AMBER, 130)
			_say("ready", 0.9 + 0.12 * ev.level, 0.0, 0)
			shake(0.05)
		"moved", "sold":
			_refresh()
			_say("drop" if ev.name == "moved" else "coin", 1.1)
		"strike":
			_hit(ev)
		"land":
			var spot := Vector3(0, LANE_Y + 0.1, z_of(ev.s))
			puff(spot)
			flash("dust", spot + Vector3(0, 0.6, 0), 4.6, 0.45)
			_say("strike", 1.25, -5.0)
			shake(0.08)
			_mark_hit(ev.hit)
		"step_on":
			if ev.enemy.weight >= 3.0:
				_say("drop", 0.75, -8.0, 200)
			_deck_up = minf(_deck_up, -0.12)
		"charged":
			_say("ready", 0.8, 0.0, 0)
			popup("SÀN ĐÃ ĐẦY!", Vector3(0, LANE_Y + 1.6, z_of(Sim.PLATE)), TEAL, 120)
			flash("ring_teal", Vector3(0, LANE_Y + 0.4, z_of(Sim.PLATE)), 6.0, 0.6)
		"fling":
			_fling(ev)
		"dead":
			_die(ev.enemy)
		"freed":
			_cages.erase(ev.enemy.id)
		"gate_hit":
			var v: EnemyView = _views[ev.enemy.id]
			_views.erase(ev.enemy.id)
			v.enter_gate()
			var spot := Vector3(LANE_X * (ev.enemy.lane * 2 - 1), LANE_Y + 1.2, z_of(sim.gate_at) - 0.3)
			popup("−%d" % ev.damage, spot, RED)
			flash("ring_red", spot, 3.0)
			_say("gate")
			shake(0.18)
			for d in _doors:
				var t := create_tween()
				t.tween_property(d, "rotation:y", 0.12 * (1.0 if d == _doors[0] else -1.0), 0.05)
				t.tween_property(d, "rotation:y", 0.0, 0.3)


## Dung lai hinh theo dung nhung gi dang co tren be.
func _refresh() -> void:
	for i in Sim.PADS:
		var t := war.pads[i]
		var v := traps[i]
		if v and (t == null or v.kind != t.kind or v.level != t.level):
			v.queue_free()
			traps[i] = null
			v = null
		if t and v == null:
			traps[i] = new_trap(t.kind, t.level, i)


func _mark_hit(hit: Array) -> void:
	for e: BattleSim.Enemy in hit:
		if _views.has(e.id):
			_views[e.id].hurt()


func _hit(ev: Dictionary) -> void:
	var t := traps[ev.pad]
	var hit: Array = ev.hit
	var spot := at(hit[0]) if not hit.is_empty() else pad_at(ev.pad)
	match ev.kind:
		"ballista":
			t.strike(spot)
			for e: BattleSim.Enemy in hit:
				_arrow(t.muzzle(), at(e, 0.9), ev.level)
			_say("bolt", randf_range(1.1, 1.3), -11.0, 110)
			_mark_hit(hit)
		"stone":
			var goal := Vector3(0, LANE_Y + 0.3, z_of(ev.s))
			t.strike()
			_boulder(t.muzzle(), goal, ev.fly, ev.level)
			_say("fling", 0.7, -9.0, 150)
		"hammer":
			var wait := t.strike()
			var ground := Vector3(0, LANE_Y + 0.1, pad_at(ev.pad).z)
			get_tree().create_timer(wait).timeout.connect(func() -> void:
				puff(ground)
				flash("impact", ground + Vector3(0, 0.7, 0), 3.4 + 0.4 * ev.level, 0.25)
				_say("strike", 1.1 - 0.05 * ev.level, -4.0)
				shake(0.06 + 0.03 * ev.level)
				_mark_hit(hit))
		"spikes":
			t.strike()
			_say("stab", 1.1, -8.0)
			_mark_hit(hit)
		"bridge":
			t.strike()
			_say("fling", 1.1, -5.0)
			puff(Vector3(LANE_X * (ev.pad % 2 * 2 - 1), LANE_Y + 0.1, pad_at(ev.pad).z))
			_mark_hit(hit)
		"cage":
			t.strike(spot, ev.hold)
			_cages[hit[0].id] = ev.pad
			_say("snap", 1.3, -7.0)


func _arrow(from: Vector3, to: Vector3, level: int) -> void:
	var b := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.07 + 0.03 * level
	c.height = 1.1 + 0.3 * level
	c.radial_segments = 5
	c.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = TEAL if level < 3 else AMBER
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	c.material = mat
	b.mesh = c
	add_child(b)
	b.look_at_from_position(from, to)
	b.rotate_object_local(Vector3.RIGHT, -PI / 2)
	var t := create_tween()
	t.tween_property(b, "position", to, 0.12)
	t.tween_callback(func() -> void:
		flash("impact", to, 1.1 + 0.25 * level, 0.18)
		b.queue_free())


func _boulder(from: Vector3, to: Vector3, time: float, level: int) -> void:
	var src: Node3D = (load("res://assets/models/traps/stone_launcher.glb") as PackedScene).instantiate()
	var b := src.find_child("Boulder", true, false) as MeshInstance3D
	b.owner = null
	b.get_parent().remove_child(b)
	src.free()
	add_child(b)
	b.scale = Vector3.ONE * (0.8 + 0.25 * level)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		b.position = from.lerp(to, k) + Vector3(0, 3.2 * 4.0 * k * (1.0 - k), 0)
		b.rotation.x = -k * 7.0, 0.0, 1.0, time)
	t.tween_callback(b.queue_free)


func _die(e: BattleSim.Enemy) -> void:
	if _cages.has(e.id):
		var pad: int = _cages[e.id]
		if traps[pad]:
			traps[pad].release()
		_cages.erase(e.id)
	if not _views.has(e.id):
		return
	var v: EnemyView = _views[e.id]
	_views.erase(e.id)
	if e.boss:
		flash("star", v.position + Vector3(0, 1.5, 0), 7.0, 0.7)
		flash("smoke", v.position + Vector3(0, 1.0, 0), 6.0, 0.8)
		_say("snap", 0.7)
		shake(0.35)
	v.squash()
	_say("hurt", randf_range(1.1, 1.4), -12.0, 120)


## Linh bay vong qua tuong hai ben, xoay tit.
func _fling(ev: Dictionary) -> void:
	_deck_up = 1.0
	var mid := Vector3(0, LANE_Y + 0.6, z_of(Sim.PLATE))
	flash("ring_teal", mid, 9.0, 0.5)
	flash("dust", mid, 7.0, 0.6)
	puff(mid)
	Sfx.play("fling", 0.8)
	Sfx.play("strike", 0.85, -3.0)
	shake(0.4)
	for e: BattleSim.Enemy in ev.gone:
		if not _views.has(e.id):
			continue
		var v: EnemyView = _views[e.id]
		_views.erase(e.id)
		v._bar.visible = false
		var from := v.position
		var out := signf(from.x) if from.x != 0.0 else 1.0
		var to := Vector3(out * randf_range(7.5, 10.5), -1.0, from.z + randf_range(-3.0, 2.0))
		var high := randf_range(5.0, 8.5)
		var spin := Vector3(randf_range(-9, 9), randf_range(-6, 6), out * -randf_range(7, 13))
		var t := create_tween()
		t.tween_interval(randf_range(0.0, 0.06))
		t.tween_method(func(k: float) -> void:
			v.position = from.lerp(to, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)
			v.rotation = spin * k, 0.0, 1.0, randf_range(0.95, 1.25))
		t.tween_callback(v.queue_free)
	_mark_hit(ev.hit)
	var n: int = ev.gone.size()
	if n > 0:
		popup("HẤT ×%d!" % n, mid + Vector3(0, 2.4, 0), AMBER, 150 + 8 * mini(n, 12))
	if ev.bonus > 0:
		popup("+%d SẮT" % ev.bonus, mid + Vector3(0, 0.9, 0), TEAL, 100)


## Mau o be: sang khi dang cam bay va tha duoc vao do.
func paint(kind := "", level := 1, from := -1) -> void:
	for i in Sim.PADS:
		var how := war.fits(kind, level, i, from) if kind != "" else ""
		var free := war.pads[i] == null
		_mark_nodes[i].visible = free or how == "merge"
		_marks[i].set_shader_parameter("ready", 1.0 if how in ["place", "merge"] else 0.0)
		_marks[i].set_shader_parameter("tint", AMBER if how == "merge" else TEAL if how == "place" else Color(0.9, 0.85, 0.8, 0.4))


func tick(delta: float, ahead: float, moving: bool) -> void:
	var full := war.charge >= 0.999
	_deck_up = lerpf(_deck_up, 0.0, 1.0 - exp(-7.0 * delta))
	for lane in 2:
		var x := LANE_X * (lane * 2 - 1)
		_decks[lane].position = Vector3(x, LANE_Y - DECK - 0.12 * war.charge + maxf(_deck_up, -0.1) * 1.3, z_of(Sim.PLATE))
		_decks[lane].rotation.z = -_deck_up * 0.7 * (lane * 2 - 1) if _deck_up > 0.02 else 0.0
	_deck_glow.set_shader_parameter("ready", 1.0 if full else 0.0)
	_deck_glow.set_shader_parameter("tint", (AMBER if not war.on_plate().is_empty() else TEAL) if full else Color(0.9, 0.85, 0.8, 0.12 + 0.3 * war.charge))
	for e in war.enemies:
		if not _views.has(e.id):
			continue
		var v: EnemyView = _views[e.id]
		var still := war.held.has(e.id)
		var s := e.s + (0.0 if still else e.speed * Sim.DT * ahead)
		v.shown = s if absf(s - v.shown) < 0.4 else move_toward(v.shown, s, delta * 16.0)
		v.position = Vector3(v.lane_x + v.side_offset, LANE_Y, z_of(v.shown))
		v.animate(v.shown, camera.global_basis, moving and not still, delta)
	_shake = move_toward(_shake, 0.0, delta * 0.9)
	camera.position = _cam_home + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
