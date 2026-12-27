extends BattleView
## Canh che do Thu Thanh. Dung lai anh sang, duong, tuong, bui va hieu ung cua BattleView;
## `sim` cua lop cha chi la khung kich thuoc (do dai duong, khoang ho cho san), luat nam o `war`.

const Sim := preload("res://game/siege/siege_sim.gd")
const TrapView := preload("res://game/siege/trap_view.gd")
const Fx := preload("res://game/siege/fx.gd")
const AimView := preload("res://game/siege/aim_view.gd")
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
var fx: Fx
var aim: AimView
var pull := 0.0                          ## dang keo na manh bao nhieu (0..1), san trung xuong theo
var _flying := {}                        ## id -> [hinh, du lieu cu bay, diem xuat phat, vong xoay]
var _spin := {}                          ## id -> goc dang lan
var _shields := {}                       ## id trum -> vo khien
var _landed := 0
var _seals := {}                         ## be -> [an dang quay duoi long, lan dung]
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
	fx = Fx.new()
	add_child(fx)
	fx.setup(camera)
	aim = AimView.new()
	add_child(aim)
	fx.play("puff_a", Vector3(0, LANE_Y, z_of(6.0)), 0.02, 0.1)      # may nap san bo ve o khung hinh dau
	fx.burst("dust", Vector3(0, -6, 0), 0.05)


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
			if war.guard.has(e.id):
				_shields[e.id] = _make_shield(v)
			if e.boss:
				_say("roar")
				shake(0.12)
		"placed":
			traps[ev.pad] = new_trap(war.pads[ev.pad].kind, 1, ev.pad)
			traps[ev.pad].pop()
			fx.burst("dust", pad_at(ev.pad) + Vector3(0, 0.1, 0), 1.1)
			fx.play("shock", pad_at(ev.pad) + Vector3(0, 0.12, 0), 3.0, 0.35, {"way": Fx.FLAT})
			_say("drop", 1.1)
		"merged":
			_refresh()
			traps[ev.pad].pop(true)
			var foot := pad_at(ev.pad) + Vector3(0, 0.12, 0)
			fx.play("beam", foot + Vector3(0, 0, 0.7), 2.6 + 0.3 * ev.level, 0.75, {"way": Fx.STAND, "start": 0.7, "hold": 0.4, "near": 1.4})
			fx.play("seal", foot, 3.2, 0.7, {"way": Fx.FLAT, "spin": 2.5, "hold": 0.4, "near": 1.0})
			fx.play("shock", foot, 3.8, 0.4, {"way": Fx.FLAT})
			flash("star", pad_at(ev.pad) + Vector3(0, 1.4, 0), 3.4, 0.5)
			popup("CẤP %d!" % ev.level, pad_at(ev.pad) * Vector3(0.72, 1, 1) + Vector3(0, 2.0, 0), AMBER, 130)
			_say("ready", 0.9 + 0.12 * ev.level, 0.0, 0)
			shake(0.05)
		"moved", "sold":
			_refresh()
			_say("drop" if ev.name == "moved" else "coin", 1.1)
		"strike":
			_hit(ev)
		"land":
			var spot := Vector3(0, LANE_Y + 0.1, z_of(ev.s))
			_slam(spot, ev.level, 1.0)
			fx.play("boom", spot + Vector3(0, 0.6, 0), 2.6 + 0.4 * ev.level, 0.42, {"roll": randf() * TAU, "hold": 0.25})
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
			var deck := Vector3(0, LANE_Y + 0.12, z_of(Sim.PLATE))
			fx.play("seal", deck, 4.4, 1.0, {"way": Fx.FLAT, "spin": 2.0, "hold": 0.5, "near": 1.1})
			for x: float in [-LANE_X, LANE_X]:
				fx.play("geyser", deck + Vector3(x, 0, 0.5), 2.0, 0.6, {"way": Fx.STAND, "start": 0.3, "hold": 0.4, "near": 1.2})
		"fling":
			_fling(ev)
		"dead":
			_die(ev.enemy)
		"freed":
			if _cages.has(ev.enemy.id):
				_open_seal(_cages[ev.enemy.id])
				if ev.get("forced", false) and traps[_cages[ev.enemy.id]]:
					traps[_cages[ev.enemy.id]].release()
			_cages.erase(ev.enemy.id)
		"crash":
			_crash(ev)
		"bump":
			var spot := at(ev.enemy, 0.7)
			fx.play("clash", spot, 1.8, 0.24, {"roll": randf() * TAU})
			fx.burst("dust", spot - Vector3(0, 0.6, 0), 0.5)
			_say("strike", randf_range(1.35, 1.6), -8.0, 60)
			_mark_hit([ev.enemy])
		"bowled":
			var spot := Vector3(0, LANE_Y + 1.6, z_of(maxf(ev.at, 3.4)))
			if ev.n < 2:
				return
			popup("NGÃ %d TÊN!" % ev.n if ev.n < 6 else "NGÃ RẠP ×%d!" % ev.n, spot, AMBER, 125 + 7 * mini(ev.n, 14))
			if ev.bonus > 0:
				popup("+%d SẮT" % ev.bonus, spot - Vector3(0, 1.4, 0), TEAL, 95)
			_say("coin", 0.9, 0.0, 0)
		"guard_hit":
			var v: EnemyView = _views[ev.enemy.id]
			_flash_shield(ev.enemy.id)
			fx.play("clash", v.position + Vector3(0, 1.3, 0), 3.2, 0.3, {"roll": randf() * TAU})
			_say("gate", 1.5, -4.0, 60)
		"guard_broken":
			_break_shield(ev.enemy.id)
		"called":
			_say("roar", 1.2, -4.0, 0)
			popup("GỌI THÊM LÍNH!", Vector3(0, LANE_Y + 1.5, z_of(1.2)), RED, 110)
		"gate_hit":
			var v: EnemyView = _views[ev.enemy.id]
			_views.erase(ev.enemy.id)
			v.enter_gate()
			var spot := Vector3(LANE_X * (ev.enemy.lane * 2 - 1), LANE_Y + 1.2, z_of(sim.gate_at) - 1.7)
			popup("−%d" % ev.damage, spot, RED)
			flash("ring_red", spot, 3.0)
			fx.play("boom", spot, 2.4, 0.4, {"roll": randf() * TAU, "tint": Color(1.0, 0.6, 0.5)})
			fx.burst("wood", spot, 0.9)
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
			get_tree().create_timer(0.11, false).timeout.connect(_mark_hit.bind(hit))      # luc ten toi noi
		"stone":
			var goal := Vector3(0, LANE_Y + 0.3, z_of(ev.s))
			t.strike()
			_boulder(t.muzzle(), goal, ev.fly, ev.level)
			_say("fling", 0.7, -9.0, 150)
		"hammer":
			var wait := t.strike()
			var ground := Vector3(0, LANE_Y + 0.1, pad_at(ev.pad).z)
			get_tree().create_timer(wait, false).timeout.connect(func() -> void:
				_slam(ground, ev.level, 1.25)
				fx.play("clash", ground + Vector3(0, 0.6, 0), 4.0 + 0.4 * ev.level, 0.3, {"roll": randf() * TAU})
				if ev.level >= 3:
					fx.play("boom", ground + Vector3(0, 0.4, 0), 2.2 + 0.4 * ev.level, 0.36, {"roll": randf() * TAU, "hold": 0.2})
				_say("strike", 1.1 - 0.05 * ev.level, -4.0)
				shake(0.06 + 0.03 * ev.level)
				_mark_hit(hit))
		"spikes":
			t.strike()
			_say("stab", 1.1, -8.0)
			var lane := Vector3(LANE_X * (ev.pad % 2 * 2 - 1), LANE_Y + 0.1, pad_at(ev.pad).z)
			fx.play("crack", lane, 2.2 + 0.2 * ev.level, 0.6, {"way": Fx.FLAT, "roll": randf() * TAU, "start": 0.6})
			fx.play("geyser", lane + Vector3(0, 0, 0.7), 2.3 + 0.25 * ev.level, 0.42, {"way": Fx.STAND, "start": 0.35, "hold": 0.4, "near": 1.6})
			fx.burst("chips", lane, 0.7)
			for e: BattleSim.Enemy in hit.slice(0, 3):
				fx.play("hit_teal", at(e, 0.9), 1.3, 0.2, {"roll": randf() * TAU, "wait": 0.04})
			_mark_hit(hit)
		"bridge":
			t.strike()
			_say("fling", 1.1, -5.0)
			var lane := Vector3(LANE_X * (ev.pad % 2 * 2 - 1), LANE_Y + 0.1, pad_at(ev.pad).z)
			# gio lua nguoc duong, day linh lui ve phia ho den
			for x: float in [-0.45, 0.45]:
				fx.play("gust", lane + Vector3(x, 0.7, 0.4), 3.6 + 0.3 * ev.level, 0.45, {"way": Fx.ALONG, "dir": Vector3(x * 0.3, 0, -1), "to": lane + Vector3(x * 1.4, 0.7, -2.6), "start": 0.5, "near": 0.8, "wait": 0.05, "tall": 1.0 if x < 0.0 else -1.0})
			fx.play("shock", lane, 2.8 + 0.3 * ev.level, 0.35, {"way": Fx.FLAT, "wait": 0.06})
			fx.burst("dust", lane)
			fx.burst("wood", lane, 0.6)
			_mark_hit(hit)
		"cage":
			t.strike(spot, ev.hold)
			_cages[hit[0].id] = ev.pad
			var seal := fx.play("seal", spot + Vector3(0, 0.1, 0), 2.6 + 0.2 * ev.level, ev.hold + 0.1, {"way": Fx.FLAT, "spin": 1.4, "hold": 0.85, "wait": 0.1, "near": 0.4})
			_seals[ev.pad] = [seal, seal.born]
			fx.play("hit_teal", spot + Vector3(0, 1.0, 0), 2.6, 0.26, {"roll": randf() * TAU, "wait": 0.13})
			fx.play("clash", spot + Vector3(0, 0.6, 0), 2.6, 0.3, {"roll": randf() * TAU, "wait": 0.14})
			fx.burst("dust", spot + Vector3(0, 0.1, 0), 0.7)
			_say("snap", 1.3, -7.0)


## Bua, da roi, trum guc: dat nut, song chan, da vun va bui; cap cang cao cang to.
func _slam(spot: Vector3, level: int, big: float) -> void:
	var size := (3.0 + 0.4 * level) * big
	fx.play("crack", spot, size, 0.85, {"way": Fx.FLAT, "roll": randf() * TAU, "start": 0.65, "hold": 0.45})
	fx.play("shock", spot + Vector3(0, 0.05, 0), size * 1.35, 0.42, {"way": Fx.FLAT, "start": 0.3, "hold": 0.2})
	fx.burst("dust", spot, 0.9 * big)
	fx.burst("chips", spot, (0.7 + 0.12 * level) * big)


func _open_seal(pad: int) -> void:
	if _seals.has(pad):
		fx.stop(_seals[pad][0], _seals[pad][1])
		_seals.erase(pad)


## Mui ten sang bay kem vet; tu cap 3 thanh sao choi lua va no nho khi trung.
func _arrow(from: Vector3, to: Vector3, level: int) -> void:
	var dir := to - from
	var hot := level >= 3
	var size := 2.0 + 0.3 * level
	var tip := dir.normalized() * size * 0.42
	fx.play("clash" if hot else "hit_teal", from + dir.normalized() * 0.7, 1.2 + 0.2 * level, 0.16, {"roll": randf() * TAU})
	fx.play("comet" if hot else "bolt", from - tip * 0.4, size, 0.13, {"way": Fx.ALONG, "dir": dir, "to": to - tip, "start": 0.8, "hold": 1.0, "near": 0.8, "tall": 0.75 if hot else 1.5})
	fx.play("comet" if hot else "bolt", (from + to) * 0.5, dir.length(), 0.24, {"way": Fx.ALONG, "dir": dir, "start": 0.9, "hold": 0.0, "near": 0.7, "tall": 0.3 if hot else 0.8, "wait": 0.09, "tint": Color(1, 1, 1, 0.75)})
	fx.play("boom" if hot else "hit_teal", to, 1.5 + 0.2 * level, 0.26, {"roll": randf() * TAU, "wait": 0.12, "hold": 0.25})
	fx.play("clash", to, 1.7 + 0.25 * level, 0.24, {"roll": randf() * TAU, "wait": 0.12})


func _boulder(from: Vector3, to: Vector3, time: float, level: int) -> void:
	var src: Node3D = (load("res://assets/models/traps/stone_launcher.glb") as PackedScene).instantiate()
	var b := src.find_child("Boulder", true, false) as MeshInstance3D
	b.owner = null
	b.get_parent().remove_child(b)
	src.free()
	add_child(b)
	b.scale = Vector3.ONE * (0.8 + 0.25 * level)
	fx.play("puff_a", from, 1.6, 0.3, {"roll": randf() * TAU, "hold": 0.1, "power": 1.0})
	var t := create_tween()
	var left := [0]
	t.tween_method(func(k: float) -> void:
		b.position = from.lerp(to, k) + Vector3(0, 3.2 * 4.0 * k * (1.0 - k), 0)
		if int(k * 9.0) > left[0]:           # vet khoi (cap cao: lua) de lai doc duong bay
			left[0] = int(k * 9.0)
			fx.play("puff_a" if level < 3 else "boom", b.position, 0.75 + 0.15 * level, 0.38, {"roll": randf() * TAU, "start": 1.0, "hold": 0.0, "near": 0.0, "power": 1.0, "tint": Color(1, 1, 1, 0.8)})
		b.rotation.x = -k * 7.0, 0.0, 1.0, time)
	t.tween_callback(b.queue_free)


func _die(e: BattleSim.Enemy) -> void:
	if _cages.has(e.id):
		var pad: int = _cages[e.id]
		if traps[pad]:
			traps[pad].release()
		_open_seal(pad)
		_cages.erase(e.id)
	if not _views.has(e.id):
		return
	var v: EnemyView = _views[e.id]
	_views.erase(e.id)
	_spin.erase(e.id)
	if e.boss:
		if _shields.has(e.id):
			_break_shield(e.id)
		flash("star", v.position + Vector3(0, 1.5, 0), 7.0, 0.7)
		_slam(v.position + Vector3(0, 0.1, 0), 4, 1.6)
		fx.play("boom", v.position + Vector3(0, 1.2, 0), 5.2, 0.6, {"roll": randf() * TAU})
		fx.burst("smoke", v.position + Vector3(0, 0.6, 0), 1.6)
		_say("snap", 0.7)
		shake(0.35)
	else:
		fx.play("puff_a", v.position + Vector3(0, 0.6, 0), 1.7, 0.4, {"roll": randf() * TAU, "hold": 0.1, "near": 0.4, "wait": 0.06, "to": v.position + Vector3(0, 1.3, 0), "power": 1.0})
	v.squash()
	_say("hurt", randf_range(1.1, 1.4), -12.0, 120)


func _spot(x: float, s: float, up := 0.1) -> Vector3:
	return Vector3(x, LANE_Y + up, z_of(s))


## San bat len, ca dam bay ve cho da ngam. Cho roi do luat tinh, hinh bay theo dong ho cua luat.
func _fling(ev: Dictionary) -> void:
	_deck_up = 1.0
	_landed = 0
	var mid := Vector3(0, LANE_Y + 0.6, z_of(Sim.PLATE))
	var deck := mid - Vector3(0, 0.45, 0)
	var goal := _spot(ev.aim.x, ev.aim.y, 0.6)
	fx.play("crack", deck, 5.6, 1.1, {"way": Fx.FLAT, "roll": randf() * TAU, "start": 0.6, "hold": 0.5})
	fx.play("shock", deck + Vector3(0, 0.05, 0), 8.0, 0.45, {"way": Fx.FLAT, "hold": 0.2, "start": 0.25})
	flash("ring_teal", mid, 7.0, 0.4, true)
	for x: float in [-LANE_X, LANE_X]:
		fx.play("geyser", deck + Vector3(x, 0, 0.9), 3.0, 0.5, {"way": Fx.STAND, "start": 0.3, "hold": 0.45, "near": 0.6})
		fx.play("gust", mid + Vector3(x, 0.8, 0), 4.0, 0.5, {"way": Fx.ALONG, "dir": goal - mid + Vector3(0, 1.5, 0), "to": (mid + goal) * 0.5 + Vector3(x, 2.6, 0), "start": 0.4, "near": 1.0, "tall": signf(x)})
		fx.burst("chips", deck + Vector3(x, 0, 0), 1.3)
		fx.burst("dust", deck + Vector3(x, 0, 0), 1.3)
	Sfx.play("fling", 0.8)
	Sfx.play("strike", 0.85, -3.0)
	shake(0.3)
	for q: Dictionary in ev.shots:
		var e: BattleSim.Enemy = q.enemy
		if not _views.has(e.id):
			continue
		var v: EnemyView = _views[e.id]
		_views.erase(e.id)
		_spin.erase(e.id)
		v._bar.visible = false
		v._weight.visible = false
		_flying[e.id] = [v, q, v.position, Vector3(-randf_range(7, 12), randf_range(-5, 5), randf_range(-3, 3))]
	_mark_hit(ev.hit)
	var n: int = ev.gone.size()
	if n > 0:
		popup("HẤT ×%d!" % n, mid + Vector3(0, 0, 3.0), AMBER, 110 + 5 * mini(n, 12))
	if ev.bonus > 0:
		popup("+%d SẮT" % ev.bonus, mid + Vector3(0, 0, 4.3), TEAL, 90)


func _fly(ahead: float) -> void:
	for id: int in _flying:
		var f: Array = _flying[id]
		var q: Dictionary = f[1]
		var k := clampf(1.0 - (q.t - ahead * Sim.DT) / q.fly, 0.0, 1.0)
		var from: Vector3 = f[2]
		var to := _spot(q.x, q.s, 0.15)
		var v: EnemyView = f[0]
		v.position = from.lerp(to, k) + Vector3(0, AimView.height(from.distance_to(to)) * 4.0 * k * (1.0 - k), 0)
		v.rotation = (f[3] as Vector3) * k


## Mot ten roi xuong dau: tieng, bui, song chan; ten dau tien va ten nang thi no to.
func _crash(ev: Dictionary) -> void:
	var q: Dictionary = ev.shot
	var e: BattleSim.Enemy = q.enemy
	var spot := _spot(q.x, q.s)
	if _flying.has(e.id):
		var v: EnemyView = _flying[e.id][0]
		_flying.erase(e.id)
		v.position = spot
		v.rotation = Vector3(0, randf() * TAU, 0)
		v.squash()
	var big := 0.55 + 0.22 * sqrt(e.weight)
	_landed += 1
	if _landed == 1 or e.weight >= 3.0:
		_slam(spot, 1, big * 1.15)
		fx.play("boom", spot + Vector3(0, 0.5, 0), 3.0 * big, 0.4, {"roll": randf() * TAU, "hold": 0.2})
		shake(0.16 + 0.05 * e.weight)
		_say("strike", 0.8, 0.0, 0)
	else:
		fx.play("shock", spot, 2.6 * big, 0.32, {"way": Fx.FLAT, "start": 0.3})
		fx.burst("dust", spot, 0.7 * big)
		shake(0.08)
		_say("strike", randf_range(1.0, 1.3), -5.0, 45)
	for o: BattleSim.Enemy in ev.hit.slice(0, 3):
		fx.play("clash", at(o, 0.8), 1.8, 0.24, {"roll": randf() * TAU})
	_mark_hit(ev.hit)


# --- khien trum
func _make_shield(v: EnemyView) -> MeshInstance3D:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/siege/guard.gdshader")
	var ball := SphereMesh.new()
	ball.radius = 1.25
	ball.height = 2.9
	ball.radial_segments = 24
	ball.rings = 12
	ball.material = look
	var n := MeshInstance3D.new()
	n.mesh = ball
	n.position.y = 1.15
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.add_child(n)
	return n


func _flash_shield(id: int) -> void:
	var n: MeshInstance3D = _shields.get(id)
	if n == null:
		return
	var look := (n.mesh as SphereMesh).material as ShaderMaterial
	create_tween().tween_method(func(k: float) -> void: look.set_shader_parameter("hit", k), 1.0, 0.0, 0.3)


func _break_shield(id: int) -> void:
	if not _shields.has(id):
		return
	var n: MeshInstance3D = _shields[id]
	_shields.erase(id)
	var spot := n.global_position
	n.queue_free()
	fx.play("boom", spot, 5.0, 0.55, {"roll": randf() * TAU})
	fx.play("clash", spot, 7.0, 0.5, {"roll": randf() * TAU})
	_slam(spot - Vector3(0, 1.0, 0), 3, 1.4)
	fx.burst("wood", spot, 1.5)
	popup("VỠ KHIÊN!", Vector3(0, LANE_Y + 0.6, maxf(spot.z + 3.0, z_of(3.5))), TEAL, 160)
	_say("snap", 0.7, 2.0, 0)
	shake(0.4)


# --- ngam
## Ve duong ngam. Tra ve so ten se nga ngay khi dam linh roi xuong.
func show_aim(to: Vector2, delta: float) -> int:
	var shots := war.volley(to)
	var spots := PackedVector3Array()
	var low := Vector2(INF, INF)
	var high := -low
	for q in shots:
		spots.append(_spot(q.x, q.s, 0.25))
		low = low.min(Vector2(q.x, q.s))
		high = high.max(Vector2(q.x, q.s))
	if shots.is_empty():
		low = Sim.clamp_aim(to)
		high = low
	var hits := war.in_reach(shots).size()
	var mid := (low + high) * 0.5
	aim.show_at(Vector3(0, LANE_Y + 0.5, z_of(Sim.PLATE)), _spot(mid.x, mid.y), spots, (high - low) + Vector2.ONE * Sim.THROW_R * 1.8, hits, camera.global_basis, delta)
	return hits


func hide_aim() -> void:
	aim.visible = false
	pull = 0.0


## Ngon tay co dang o tren san hat khong (keo thang tu san cung duoc).
func on_deck(point: Vector2) -> bool:
	var a := camera.unproject_position(Vector3(-2.3, LANE_Y, z_of(Sim.PLATE - 1.3)))
	var b := camera.unproject_position(Vector3(2.3, LANE_Y, z_of(Sim.PLATE + 1.3)))
	return Rect2(a, b - a).has_point(point)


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
		_decks[lane].position = Vector3(x, LANE_Y - DECK - 0.12 * war.charge - 0.35 * pull + maxf(_deck_up, -0.1) * 1.3, z_of(Sim.PLATE))
		_decks[lane].rotation.z = -_deck_up * 0.7 * (lane * 2 - 1) if _deck_up > 0.02 else 0.0
	_deck_glow.set_shader_parameter("ready", 1.0 if full else 0.0)
	_deck_glow.set_shader_parameter("tint", (AMBER if not war.on_plate().is_empty() else TEAL) if full else Color(0.9, 0.85, 0.8, 0.12 + 0.3 * war.charge))
	for e in war.enemies:
		if not _views.has(e.id):
			continue
		var v: EnemyView = _views[e.id]
		var still := war.held.has(e.id) or war.rolling.has(e.id) or war.dazed.has(e.id)
		var s := e.s + (0.0 if still else e.speed * Sim.DT * ahead)
		v.shown = s if absf(s - v.shown) < 0.4 else move_toward(v.shown, s, delta * 16.0)
		v.position = Vector3(v.lane_x + v.side_offset, LANE_Y, z_of(v.shown))
		if war.rolling.has(e.id):            # lan long loc nguoc len duong
			_spin[e.id] = _spin.get(e.id, 0.0) - war.rolling[e.id] * 1.7 * delta
			v.rotation.x = _spin[e.id]
			v.position.y += 0.55
		elif _spin.has(e.id):                # nam choang roi gang day
			v.rotation.x = lerp_angle(v.rotation.x, 0.0, 1.0 - exp(-7.0 * delta))
			if not war.dazed.has(e.id):
				_spin.erase(e.id)
				v.rotation.x = 0.0
		v.animate(v.shown, camera.global_basis, moving and not still, delta)
	_fly(ahead)
	_shake = move_toward(_shake, 0.0, delta * 0.9)
	camera.position = _cam_home + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
